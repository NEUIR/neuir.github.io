// Generate images in the authoring staging directory and return their dimensions.
const fs = require('node:fs/promises');
const path = require('node:path');
const sharp = require('sharp');

const [src, folder, slug, root, size] = process.argv.slice(2);

if (!src || !folder || !root || !/^[a-z0-9]+(?:-[a-z0-9]+)*$/.test(slug || "")) {
  console.error('用法: node scripts/add_image.cjs <源图> <projects|headshots> <slug> <staging-directory> [--wide]');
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
  const sizes = folder === 'headshots' ? [360] : [320, 480, 640];
  if (folder === 'projects' && size === '--wide') sizes.push(960);
  const metadata = {};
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

  console.log(JSON.stringify(metadata));
})().catch(error => {
  console.error(`图片处理失败: ${error.message}`);
  process.exit(1);
});
