import { atom, read, update } from 'claude-code'
import type { EngineInterface, Register } from 'claude-code'

import type { FooterStatus } from '../types'

const current = atom(
  { plugin: 'footer-status', key: 'current' } as const,
  { percent: null, weekly: null, rcUrl: null } as FooterStatus,
)

const POLL_MS = 1000
const BAR_CELLS = 12

// A half-cell dash draws one segment per cell, so every segment comes out the same size.
const LIT_SEGMENT = '╸'
const UNLIT_SEGMENT = '╴'
const UNLIT_GREY = '#3e3e3e'
const RC_OFF_GREY = '#5a5a5a'

const hexByte = (value: number) => value.toString(16).padStart(2, '0')

// Lit segments brighten from left to right, like a level meter in grey.
const segmentGrey = (index: number) => {
  const level = hexByte(Math.round(110 + (135 * index) / (BAR_CELLS - 1)))

  return `#${level}${level}${level}`
}

const litSegments = (percent: number) =>
  percent <= 0 ? 0 : Math.min(BAR_CELLS, Math.max(1, Math.round((percent / 100) * BAR_CELLS)))

// Claude Code keeps no public Remote Control state, but each running session has a file
// holding `bridgeSessionId`. Undocumented: if it ever goes away, rc just reads as off.
let sessionFile: string | undefined

const configDir = async ($: EngineInterface) =>
  (await $.env.get('CLAUDE_CONFIG_DIR')) ?? `${await $.env.get('HOME')}/.claude`

const readSessionFile = async ($: EngineInterface, path: string, id: string) => {
  const parsed = JSON.parse(await $.fs.read(path)) as { sessionId?: string; bridgeSessionId?: string | null }

  return parsed.sessionId === id ? parsed : undefined
}

const findRemoteControlUrl = async ($: EngineInterface) => {
  const id = await $.session.id()
  const cached = sessionFile === undefined ? undefined : await readSessionFile($, sessionFile, id).catch(() => undefined)
  let session = cached
  if (session === undefined) {
    sessionFile = undefined
    const dir = `${await configDir($)}/sessions`
    for (const entry of await $.fs.list(dir)) {
      if (!entry.name.endsWith('.json')) continue
      const path = `${dir}/${entry.name}`
      session = await readSessionFile($, path, id).catch(() => undefined)
      if (session !== undefined) {
        sessionFile = path
        break
      }
    }
  }

  return session?.bridgeSessionId ? `https://claude.ai/code/${session.bridgeSessionId}` : null
}

// The API reports the weekly limit only in a session's own responses, so an idle session's
// reading goes stale. The limit is per account: sessions share their newest reading in a file.
type WeeklyReading = { percentUsed: number; resetsAt?: string }

const hasExpired = (reading: WeeklyReading, now: number) =>
  reading.resetsAt !== undefined && Date.parse(reading.resetsAt) <= now

// Is `own` newer than `shared`, when this session has only just seen `own`? A later reset means a
// newer week; within one week usage only climbs.
const isNewer = (own: WeeklyReading, shared: WeeklyReading) => {
  const ownReset = own.resetsAt === undefined ? 0 : Date.parse(own.resetsAt)
  const sharedReset = shared.resetsAt === undefined ? 0 : Date.parse(shared.resetsAt)
  const HOUR = 3_600_000

  return Math.abs(ownReset - sharedReset) > HOUR ? ownReset > sharedReset : own.percentUsed > shared.percentUsed
}

let lastOwnKey: string | undefined

const syncWeekly = async ($: EngineInterface, own: WeeklyReading | undefined) => {
  const now = await $.clock.now()
  const path = `${await configDir($)}/footer-status-weekly.json`
  const stored = await $.fs
    .read(path)
    .then(text => JSON.parse(text) as WeeklyReading)
    .catch(() => undefined)
  const shared = stored !== undefined && !hasExpired(stored, now) ? stored : undefined
  const live = own !== undefined && !hasExpired(own, now) ? own : undefined
  const key = live === undefined ? undefined : `${live.percentUsed}|${live.resetsAt}`
  const isFirstSighting = lastOwnKey === undefined
  // A reading that changed came from a response this session just got, so it is the latest word.
  const isFresh = key !== undefined && key !== lastOwnKey && !isFirstSighting
  lastOwnKey = key ?? lastOwnKey

  if (live !== undefined && (shared === undefined || isFresh || (isFirstSighting && isNewer(live, shared)))) {
    await $.fs.write(path, JSON.stringify(live)).catch(() => undefined)

    return live
  }

  return shared ?? live
}

const poll = async ($: EngineInterface) => {
  const [usage, rcUrl] = await Promise.all([$.session.usage(), findRemoteControlUrl($).catch(() => null)])
  const percent = usage.context.percent === undefined ? null : Math.round(usage.context.percent)
  const ownWeekly = usage.rateLimits.find(limit => limit.kind === 'seven_day')
  const weeklyReading = await syncWeekly($, ownWeekly).catch(() => ownWeekly)
  const weekly = weeklyReading === undefined ? null : Math.round(weeklyReading.percentUsed)
  const hasStatusLine = await $.fs
    .read(`${await configDir($)}/settings.json`)
    .then(text => Boolean((JSON.parse(text) as { statusLine?: unknown }).statusLine))
    .catch(() => true)
  const before = await read($, current)
  if (
    before.percent !== percent ||
    before.weekly !== weekly ||
    before.rcUrl !== rcUrl ||
    before.hasStatusLine !== hasStatusLine
  ) {
    await update($, current, () => ({ percent, weekly, rcUrl, hasStatusLine }))
  }
}

export const register: Register = on => {
  let stopPolling: (() => void) | undefined

  on('session.start', async ($, e, next) => {
    const started = await next(e)
    stopPolling?.()
    let isPolling = false
    const timer = $.clock.every(POLL_MS, () => {
      if (isPolling) return
      isPolling = true
      void poll($)
        .catch(() => undefined)
        .finally(() => {
          isPolling = false
        })
    })
    stopPolling = () => timer.cancel()

    return started
  })

  on('ui.render', { component: 'SessionMode' }, async ($, e, next) => {
    if (e.surface !== 'terminal') return next(e)

    const { Box, Button, Text } = $.ui.resolve(e)
    const { percent, weekly, rcUrl, hasStatusLine = true } = await read($, current)
    const lit = weekly === null ? 0 : litSegments(weekly)
    // The classic footer draws its own /rc, so this one is for fullscreen, the only place a plain click lands too.
    const isFullscreen = e.viewport?.isFullscreen === true

    return (
      // In fullscreen a status line reserves a row beside this slot, and this slot aligns to the
      // top of it: the margin puts it level with the permission mode line. The classic footer draws
      // its own /rc label (`/rc failed`, ...) flush against this slot's left edge, so it gets a gap.
      <Box marginTop={isFullscreen && hasStatusLine ? 1 : 0} marginLeft={isFullscreen ? 0 : 1}>
        {e.props.modes.length > 0 && <Text dimColor>{e.props.modes.join(' & ')} · </Text>}
        {percent !== null && <Text dimColor>ctx {percent}%</Text>}
        {weekly !== null && (
          <Text>
            {percent !== null && <Text dimColor> · </Text>}
            {Array.from({ length: BAR_CELLS }, (_, index) =>
              index < lit ? (
                <Text color={segmentGrey(index)}>{LIT_SEGMENT}</Text>
              ) : (
                <Text color={UNLIT_GREY}>{UNLIT_SEGMENT}</Text>
              ),
            )}
            <Text dimColor> {weekly}%</Text>
          </Text>
        )}
        {(percent !== null || weekly !== null) && isFullscreen && <Text dimColor> · </Text>}
        {isFullscreen && (
          <Button
            key="rc"
            plain
            onPress={async press => {
              if (rcUrl === null) {
                $.ui.toast('Remote Control is off. Run /remote-control to turn it on.')
                return
              }
              const copied = await $.ui.copy({ text: rcUrl, surface: press.surface })
              $.ui.toast(copied.isCopied ? 'Copied the Remote Control link' : "Couldn't copy the Remote Control link")
            }}
          >
            <Text color={rcUrl === null ? RC_OFF_GREY : 'success'}>/rc</Text>
          </Button>
        )}
      </Box>
    )
  })
}
