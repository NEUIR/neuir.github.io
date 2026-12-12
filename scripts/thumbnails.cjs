const fs = require('node:fs/promises');
const path = require('node:path');
const sharp = require('sharp');

// Share preview widths, encoding and metadata between authoring and bulk refreshes.
module.exports = async function thumbnails(root, image, { wide = true, registered } = {}) {
  const source = path.join(root, image);
  const { width, height, pages } = await sharp(source).metadata();
  const metadata = { [image]: { width, height } };
  if (pages > 1) return metadata;

  const { dir, name } = path.posix.parse(image);
  const portrait = dir === 'images/headshots';
  const sizes = portrait ? [360] : [320, 480, 640];
  if (!portrait && wide) sizes.push(960);

  for (const size of sizes) {
    if (size >= width) continue;
    const preview = `images/thumbnails/${path.posix.basename(dir)}/${name}-${size}.webp`;
    // A refresh can repair missing files without restoring retired variants.
    if (registered?.[image] && !registered[preview]) continue;
    const target = path.join(root, preview);
    await fs.mkdir(path.dirname(target), { recursive: true });
    const info = await sharp(source).resize({ width: size, withoutEnlargement: true })
      .webp({ quality: 85, effort: 6 }).toFile(target);
    metadata[preview] = { width: info.width, height: info.height };
  }
  return metadata;
};
