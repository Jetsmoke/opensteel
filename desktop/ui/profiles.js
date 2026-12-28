// Named button layouts. The mouse stores a single layout, so profiles live in the app
// (profiles.json) and travel between devices as text. The macOS and iPad apps use the same
// format; see shared/Profiles.swift.
//
//   {"profiles": [{"name": "Example", "mapping": {"S1": {"type": 81, "code": 58}, …}}]}
//
// A profile only changes the buttons its mapping names. The apps save side buttons 1 to 12.

import { allSlots, sameAction, DISABLED } from "./catalog.js";

export const NAME_MAX = 24;

const sameName = (a, b) => a.toLowerCase() === b.toLowerCase();
export const cleanName = (name) => Array.from(name.trim()).slice(0, NAME_MAX).join("").trim();

/** Adds `profile`, replacing one of the same name in place. */
export function withProfile(profiles, profile) {
  const at = profiles.findIndex((p) => sameName(p.name, profile.name));
  return at < 0 ? [...profiles, profile] : profiles.map((p, i) => (i === at ? profile : p));
}

export const matches = (profile, mapping) =>
  Object.entries(profile.mapping).every(([id, action]) => sameAction(action, mapping[id] ?? DISABLED));

export const exportText = (profiles) =>
  JSON.stringify({ profiles: profiles.map(({ name, mapping }) => ({ name, mapping })) });

/** The profiles in pasted text, or null if it isn't Opensteel's. Buttons this app doesn't
 *  have are left out. */
export function importText(text) {
  let data;
  try { data = JSON.parse(text); } catch { return null; }
  if (!Array.isArray(data?.profiles)) return null;
  const byte = (n) => Number.isInteger(n) && n >= 0 && n <= 255;
  const found = [];
  for (const p of data.profiles) {
    if (typeof p?.name !== "string" || typeof p.mapping !== "object" || !p.mapping) return null;
    const name = cleanName(p.name);
    const mapping = {};
    for (const { id } of allSlots) {
      if (!Object.hasOwn(p.mapping, id)) continue;
      const action = p.mapping[id];
      if (!byte(action?.type) || !byte(action.code ?? 0)) return null;
      mapping[id] = { type: action.type, code: action.code ?? 0 };
    }
    if (name && Object.keys(mapping).length) found.push({ name, mapping });
  }
  return found.length ? found : null;
}
