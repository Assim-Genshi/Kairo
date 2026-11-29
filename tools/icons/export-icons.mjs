import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { lineStill, toSvg } from 'kubai-icons';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const manifestPath = path.join(__dirname, 'icons.manifest.json');
const outDir = path.resolve(__dirname, '../../swift/KairoKit/Sources/KairoKit/Resources/Icons');

const manifest = JSON.parse(await fs.readFile(manifestPath, 'utf8'));
const style = manifest.style ?? 'line';

const dynamicModule =
  style === 'line'
    ? await import('kubai-icons/line/dynamic')
    : style === 'duotone'
      ? await import('kubai-icons/duotone/dynamic')
      : await import('kubai-icons/dynamic');

const icons = Array.isArray(manifest.icons) ? manifest.icons : [];
await fs.mkdir(outDir, { recursive: true });

if (icons.length === 0) {
  console.log(`kubai-icons ready (${dynamicModule.names.length} '${style}' icons available). Add names to tools/icons/icons.manifest.json to export SVGs.`);
  process.exit(0);
}

for (const name of icons) {
  const icon = await dynamicModule.loadIcon(name);
  if (!icon) {
    throw new Error(`kubai-icons: unknown ${style} icon "${name}"`);
  }
  const svg =
    style === 'line' && icon.line
      ? lineStill(icon.line, {
          size: manifest.size ?? 24,
          color: manifest.color ?? '#000000',
          variant: manifest.variant ?? 'outline',
          s: manifest.strokeWidth ?? 1.75,
        })
      : toSvg(icon, {
          size: manifest.size ?? 24,
          color: manifest.color ?? '#000000',
          variant: manifest.variant ?? 'color',
        });
  await fs.writeFile(path.join(outDir, `${name}.svg`), `${svg}\n`, 'utf8');
}

console.log(`Exported ${icons.length} Kubai (${style}) icons to ${path.relative(path.resolve(__dirname, '../..'), outDir)}`);
