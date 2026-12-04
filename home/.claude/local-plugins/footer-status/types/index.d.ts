export type FooterStatus = {
  /** Percent of the context window in use; null until the first reading. */
  percent: number | null
  /** Percent of the weekly limit in use; null when the API has reported none. */
  weekly: number | null
  /** The session's claude.ai link while Remote Control is on; null while off. */
  rcUrl: string | null
  /** A configured status line reserves a row beside the footer, even when it prints nothing. */
  hasStatusLine?: boolean
}

declare module 'claude-code' {
  interface PluginState {
    'footer-status': { current: FooterStatus }
  }
}
