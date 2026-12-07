import type { Register } from 'claude-code'

// Per model response (turn.step): time to first token, decode speed (output tokens over
// the time from first to last chunk) and prefill speed (uncached input tokens over the
// time to first token). Main loop only; subagent steps are skipped.
const fmt = (n: number) => (n >= 100 ? n.toFixed(0) : n.toFixed(1))

export const register: Register = on => {
  let totalOut = 0
  let totalMs = 0

  // /tok-speed toggles the readout; the choice is kept across sessions.
  on('session.start', async ($, e, next) => {
    await $.command.register({ name: 'tok-speed', description: 'Toggle the tokens/sec readout in the status line' })
    return next(e)
  })

  on('command.run', { command: 'tok-speed' }, async $ => {
    const isOff = !(await $.store.get('isOff'))
    await $.store.set('isOff', isOff)
    if (isOff) $.ui.status(undefined)
    return { text: isOff ? 'tok-speed off.' : 'tok-speed on: shows after the next response.' }
  })

  on('turn.step', async function* ($, e, next) {
    if (e.agentId || (await $.store.get('isOff'))) return yield* next(e)
    const start = await $.clock.now()
    let first: number | undefined
    let end: number | undefined
    const stream = next(e)
    for await (const chunk of stream) {
      if (first === undefined && chunk.kind !== 'engine') first = await $.clock.now()
      if (chunk.kind === 'stop') end = await $.clock.now()
      yield chunk
    }
    const result = await stream.result
    const usage = result.usage
    if (!usage || first === undefined) return result
    end ??= await $.clock.now()
    const decodeMs = end - first
    const ttftMs = first - start
    const out = usage.output_tokens
    const parts: string[] = []
    if (decodeMs > 50 && out > 1) {
      totalOut += out
      totalMs += decodeMs
      parts.push(`${fmt(out / (decodeMs / 1000))} tok/s`)
    }
    parts.push(`TTFT ${(ttftMs / 1000).toFixed(1)}s`)
    const prefill = usage.input_tokens + (usage.cache_creation_input_tokens ?? 0)
    if (ttftMs > 50 && prefill > 0) parts.push(`prefill ${fmt(prefill / (ttftMs / 1000))} tok/s`)
    parts.push(`${out} out`)
    if (totalMs > 0) parts.push(`avg ${fmt(totalOut / (totalMs / 1000))} tok/s`)
    $.ui.status(parts.join(' · '))
    return result
  })
}
