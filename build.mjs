// Minifies src/ into dist/: CSS with csso, JS with terser, HTML with html-minifier-terser.
import { readFile, writeFile, mkdir, rm, copyFile, readdir } from "node:fs/promises";
import { createHash } from "node:crypto";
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
    // Append a content hash to local asset URLs so browsers never pair a new
    // page with a stale cached stylesheet or script after a deploy.
    let source = await readFile(from, "utf8");
    for (const asset of ["styles.css", "main.js", "favicon.svg"]) {
      const hash = createHash("sha256").update(await readFile(join(SRC, asset))).digest("hex").slice(0, 10);
      source = source.replaceAll(`"${asset}"`, `"${asset}?v=${hash}"`);
    }
    const html = await minifyHtml(source, {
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
