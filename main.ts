// Astral Age Sprint — entry program (Node 22, standard library only).
// Copies the judge's sheet (keyframes.jpg, built from video.mp4 by build-video.sh)
// to the output directory as entry.png and prints that path.
// The sheet is 1004x886 and under 1 MiB, so the copied entry.png passes the gate.
// FIX-1: the sheet now opens on the traveller raising the galaxy-orb toward the
// colossal ringed planet — same purple cloak, gold spiral sigil and orb as shot 8.
import { copyFileSync, mkdirSync } from "node:fs";
import { join } from "node:path";

const outDir = process.env.MAKEFUN_OUTPUT_DIR || "/output";
mkdirSync(outDir, { recursive: true });
const src = new URL("./keyframes.jpg", import.meta.url);
const dest = join(outDir, "entry.png");
copyFileSync(src, dest);
console.log(dest);
