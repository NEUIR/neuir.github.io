// 只处理一张图片：转 webp、生成缩略图、写回 _data/image_metadata.json。
// 由 scripts/add_paper.rb 与 scripts/add_member.rb 调用，也可以单独用：
//   node scripts/add_image.cjs <源图> projects <slug>
//   node scripts/add_image.cjs <源图> headshots <slug>
const fs = require('node:fs/promises');
const path = require('node:path');
const sharp = require('sharp');

const root = path.resolve(__dirname, '..');
const [src, folder, slug] = process.argv.slice(2);

if (!src || !folder || !slug) {
  console.error('用法: node scripts/add_image.cjs <源图> <projects|headshots> <slug>');
  process.exit(1);
}
if (!['projects', 'headshots'].includes(folder)) {
  console.error('folder 只能是 projects 或 headshots');
  process.exit(1);
}

(async () => {
  const target = path.join(root, 'images', folder, `${slug}.webp`);
  await fs.mkdir(path.dirname(target), { recursive: true });

  const pipeline = sharp(src).rotate();
  if (folder === 'headshots') {
    // 头像统一 479×479 方图，构图居中裁切
    await pipeline.resize(479, 479, { fit: 'cover', position: 'attention' }).webp({ quality: 88 }).toFile(target);
  } else {
    // 论文配图最大 1600 宽，不放大
    await pipeline.resize({ width: 1600, withoutEnlargement: true }).webp({ quality: 84, effort: 5 }).toFile(target);
  }

  const meta = await sharp(target).metadata();
  const sizes = folder === 'headshots' ? [360] : [320, 480, 640, 960];
  const metadataPath = path.join(root, '_data/image_metadata.json');
  const metadata = JSON.parse(await fs.readFile(metadataPath, 'utf8'));
  metadata[`images/${folder}/${slug}.webp`] = { width: meta.width, height: meta.height };

  for (const width of sizes) {
    if (meta.width <= width) continue;
    const thumb = path.join(root, 'images/thumbnails', folder, `${slug}-${width}.webp`);
    await fs.mkdir(path.dirname(thumb), { recursive: true });
    const info = folder === 'headshots'
      ? await sharp(target).resize(width, width, { fit: 'cover' }).webp({ quality: 86, effort: 6 }).toFile(thumb)
      : await sharp(target).resize({ width, withoutEnlargement: true }).webp({ quality: 85, effort: 6 }).toFile(thumb);
    metadata[`images/thumbnails/${folder}/${slug}-${width}.webp`] = { width: info.width, height: info.height };
  }

  await fs.writeFile(metadataPath, `${JSON.stringify(metadata, null, 2)}\n`);
  console.log(`images/${folder}/${slug}.webp ${meta.width}x${meta.height}`);
})().catch(error => {
  console.error(`图片处理失败: ${error.message}`);
  process.exit(1);
});
