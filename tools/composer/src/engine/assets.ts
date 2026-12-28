// The images the picture draws: the app's sprites from its asset catalog, and the desktop screenshot.

import desktopUrl from '../../../video/desktop.webp?url';

const catalog = import.meta.glob(
  [
    '../../../../Kitty/Assets.xcassets/*/*.imageset/*.png',
    '!../../../../Kitty/Assets.xcassets/Cat/cat-ginger-*/*.png',
    '!../../../../Kitty/Assets.xcassets/Cat/cat-calico-*/*.png',
  ],
  { eager: true, query: '?url', import: 'default' },
) as Record<string, string>;

/** Benjie and Hazel, the ginger and calico cats, as they looked in the ported videos, before the app's were redrawn. */
const oldCats = import.meta.glob('../../../video/old-cats/*.png', {
  eager: true,
  query: '?url',
  import: 'default',
}) as Record<string, string>;

/** Each sprite's URL, by its asset name, such as "cat-ginger-sit-0". */
const spriteUrls = new Map(
  Object.entries({ ...catalog, ...oldCats }).map(([file, url]) => [file.split('/').at(-1)!.replace(/\.png$/, ''), url]),
);

export type Image = ImageBitmap;

const sprites = new Map<string, Image>();
let desktopImage: Image | undefined;

async function load(url: string): Promise<Image> {
  const blob = await (await fetch(url)).blob();
  return createImageBitmap(blob);
}

/**
 * Loads the desktop and the named sprites, or every sprite if none are named. Drawing is synchronous, so this must
 * finish before the first frame.
 */
export async function loadAssets(names: Iterable<string> = spriteUrls.keys()): Promise<void> {
  const wanted = [...new Set(names)].filter((name) => !sprites.has(name));
  const loads = wanted.map(async (name) => {
    const url = spriteUrls.get(name);
    if (!url) throw new Error(`The asset catalog has no image called ${name}`);
    sprites.set(name, await load(url));
  });
  desktopImage ??= await load(desktopUrl);
  await Promise.all(loads);
}

export function hasSprite(name: string): boolean {
  return spriteUrls.has(name);
}

/** A sprite by its asset name. */
export function sprite(name: string): Image {
  const image = sprites.get(name);
  if (!image) throw new Error(`The asset catalog has no image called ${name}, or it has not loaded`);
  return image;
}

export function desktop(): Image {
  if (!desktopImage) throw new Error('The desktop has not loaded');
  return desktopImage;
}
