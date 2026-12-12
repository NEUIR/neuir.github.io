// Generate images in the authoring staging directory and return their dimensions.
const fs = require('node:fs/promises');
const path = require('node:path');
const sharp = require('sharp');
const thumbnails = require('./thumbnails.cjs');

const [src, folder, slug, root, previewMode] = process.argv.slice(2);

if (!src || !folder || !root || !/^[a-z0-9]+(?:-[a-z0-9]+)*$/.test(slug || "")) {
  console.error('用法: node scripts/add_image.cjs <源图> <projects|headshots> <slug> <staging-directory> [--wide]');
  process.exit(1);
}
if (!['projects', 'headshots'].includes(folder)) {
  console.error('folder 只能是 projects 或 headshots');
  process.exit(1);
}

(async () => {
  const image = `images/${folder}/${slug}.webp`;
  const target = path.join(root, image);
  await fs.mkdir(path.dirname(target), { recursive: true });

  const pipeline = sharp(src).rotate();
  if (folder === 'headshots') {
    // 头像统一 479×479 方图，构图居中裁切
    await pipeline.resize(479, 479, { fit: 'cover', position: 'attention' }).webp({ quality: 88 }).toFile(target);
  } else {
    // 论文配图最大 1600 宽，不放大
    await pipeline.resize({ width: 1600, withoutEnlargement: true }).webp({ quality: 84, effort: 5 }).toFile(target);
  }

  const metadata = await thumbnails(root, image, { wide: previewMode === '--wide' });
  console.log(JSON.stringify(metadata));
})().catch(error => {
  console.error(`图片处理失败: ${error.message}`);
  process.exit(1);
});
