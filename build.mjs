// Minifies src/ into dist/: CSS with csso, JS with terser, HTML with html-minifier-terser.
import { readFile, writeFile, mkdir, rm, copyFile, readdir } from "node:fs/promises";
import { extname, join } from "node:path";
import { minify as minifyCss } from "csso";
import { minify as minifyJs } from "terser";
import { minify as minifyHtml } from "html-minifier-terser";

const SRC = "src";
const OUT = "dist";

await rm(OUT, { recursive: true, force: true });
await mkdir(OUT, { recursive: true });

for (const name of await readdir(SRC)) {
  const from = join(SRC, name);
  const to = join(OUT, name);
  const ext = extname(name);
  if (ext === ".css") {
    await writeFile(to, minifyCss(await readFile(from, "utf8")).css);
  } else if (ext === ".js") {
    const { code } = await minifyJs(await readFile(from, "utf8"), { compress: true, mangle: true });
    await writeFile(to, code);
  } else if (ext === ".html") {
    const html = await minifyHtml(await readFile(from, "utf8"), {
      collapseWhitespace: true,
      removeComments: true,
      minifyCSS: true,
      minifyJS: true,
    });
    await writeFile(to, html);
  } else {
    await copyFile(from, to);
  }
  console.log(`built ${to}`);
}
