// The scene check: a frame's shot from the port against the Swift dump of the same frame.

export interface SceneMismatch {
  /** Where in the shot, such as "layers[2].pose.frame". */
  path: string;
  swift: unknown;
  port: unknown;
}

/** Numbers match within this relative difference, or this absolute one near zero. */
const relative = 1e-9;
const absolute = 1e-9;

const close = (a: number, b: number) => Math.abs(a - b) <= Math.max(absolute, relative * Math.max(Math.abs(a), Math.abs(b)));

/**
 * Compares a Swift dump with the port's shot. Swift names every struct's type, so a `type` the port leaves out is
 * skipped, as are Swift's closures ("function") and the port's names for drawings.
 */
export function compareScene(swift: unknown, port: unknown, path = 'shot', out: SceneMismatch[] = []): SceneMismatch[] {
  if (typeof swift === 'number' && typeof port === 'number') {
    if (!close(swift, port)) out.push({ path, swift, port });
  } else if (Array.isArray(swift) && Array.isArray(port)) {
    if (swift.length !== port.length) out.push({ path: `${path}.length`, swift: swift.length, port: port.length });
    for (let i = 0; i < Math.min(swift.length, port.length); i++) compareScene(swift[i], port[i], `${path}[${i}]`, out);
  } else if (isObject(swift) && isObject(port)) {
    for (const key of new Set([...Object.keys(swift), ...Object.keys(port)])) {
      const s = swift[key];
      const p = port[key];
      if (key === 'type' && p === undefined) continue;
      if (s === 'function' && (p === undefined || typeof p === 'function')) continue;
      if (key === 'name' && swift['type'] === 'Drawing' && s === undefined) continue;
      compareScene(s, p, `${path}.${key}`, out);
    }
  } else if (swift !== port && !(swift === null && port === undefined)) {
    out.push({ path, swift, port });
  }
  return out;
}

const isObject = (v: unknown): v is Record<string, unknown> => typeof v === 'object' && v !== null && !Array.isArray(v);
