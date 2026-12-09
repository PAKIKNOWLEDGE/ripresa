import { Resvg } from '@resvg/resvg-js';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const repo = path.resolve(here, '..');
const fontsDir = path.join(repo, 'packages/osu_ui/osu_ui/assets/ui_font/Quicksand');

const fontFiles = [
  path.join(fontsDir, 'Quicksand-Bold.ttf'),
  path.join(fontsDir, 'Quicksand-SemiBold.ttf'),
  path.join(fontsDir, 'Quicksand-Regular.ttf'),
];

function renderPng(svgPath, outPath, width) {
  const svg = fs.readFileSync(svgPath, 'utf8');
  const r = new Resvg(svg, {
    font: { fontFiles, defaultFontFamily: 'Quicksand' },
    fitTo: { mode: 'width', value: width },
  });
  const png = r.render().asPng();
  fs.mkdirSync(path.dirname(outPath), { recursive: true });
  fs.writeFileSync(outPath, png);
  console.log(`${path.relative(repo, outPath)}  ${width}px  ${(png.length / 1024).toFixed(1)} KiB`);
  return png;
}

// --- minimal ICO writer (BMP-less: PNG-compressed entries) -----------------
function writeIco(pngs, outPath) {
  const count = pngs.length;
  const header = Buffer.alloc(6);
  header.writeUInt16LE(0, 0);      // reserved
  header.writeUInt16LE(1, 2);      // type: icon
  header.writeUInt16LE(count, 4);

  const entries = [];
  let offset = 6 + 16 * count;
  for (const { size, data } of pngs) {
    const dir = Buffer.alloc(16);
    dir.writeUInt8(size >= 256 ? 0 : size, 0);   // width
    dir.writeUInt8(size >= 256 ? 0 : size, 1);   // height
    dir.writeUInt8(0, 2);                         // palette
    dir.writeUInt8(0, 3);                         // reserved
    dir.writeUInt16LE(1, 4);                      // color planes
    dir.writeUInt16LE(32, 6);                     // bpp
    dir.writeUInt32LE(data.length, 8);
    dir.writeUInt32LE(offset, 12);
    entries.push(dir);
    offset += data.length;
  }

  fs.mkdirSync(path.dirname(outPath), { recursive: true });
  fs.writeFileSync(outPath, Buffer.concat([header, ...entries, ...pngs.map(p => p.data)]));
  console.log(`${path.relative(repo, outPath)}  ${count} sizes  ${(fs.statSync(outPath).size / 1024).toFixed(1)} KiB`);
}

function pngAt(svgPath, size) {
  const svg = fs.readFileSync(svgPath, 'utf8');
  const r = new Resvg(svg, {
    font: { fontFiles, defaultFontFamily: 'Quicksand' },
    fitTo: { mode: 'width', value: size },
  });
  return { size, data: r.render().asPng() };
}

const uiAssets = path.join(repo, 'packages/osu_ui/osu_ui/assets');
const engineRes = path.join(repo, 'engine/resources');

// in-game assets (same file names, so no Lua changes are needed)
renderPng(path.join(here, 'mark.svg'), path.join(uiAssets, 'menu-gucci-logo@2x.png'), 1080);
renderPng(path.join(here, 'copyright.svg'), path.join(uiAssets, 'menu-gucci-copyright@2x.png'), 974);
renderPng(path.join(here, 'options.svg'), path.join(uiAssets, 'menu-button-options-over-gucci@2x.png'), 1166);
renderPng(path.join(here, 'welcome.svg'), path.join(uiAssets, 'gucci-welcome@2x.png'), 1451);
renderPng(path.join(here, 'welcome.svg'), path.join(repo, 'assets/gucci-welcome@2x.png'), 1451);

// window icon
renderPng(path.join(here, 'mark.svg'), path.join(engineRes, 'icon.png'), 256);

// multi-size .ico (Windows / launcher)
writeIco(
  [16, 24, 32, 48, 64, 128, 256].map(size => pngAt(path.join(here, 'mark.svg'), size)),
  path.join(engineRes, 'icon.ico'),
);
