"use client";

import { useState } from "react";
import Lightbox from "yet-another-react-lightbox";
import Captions from "yet-another-react-lightbox/plugins/captions";
import Counter from "yet-another-react-lightbox/plugins/counter";
import Thumbnails from "yet-another-react-lightbox/plugins/thumbnails";
import Zoom from "yet-another-react-lightbox/plugins/zoom";
import "yet-another-react-lightbox/styles.css";
import "yet-another-react-lightbox/plugins/captions.css";
import "yet-another-react-lightbox/plugins/counter.css";
import "yet-another-react-lightbox/plugins/thumbnails.css";
import { GalleryImage } from "@/lib/types/gallery";
import MasonryGrid from "./MasonryGrid";

export default function GalleryLightbox({ images }: { images: GalleryImage[] }) {
  const [index, setIndex] = useState(-1);

  return (
    <>
      <MasonryGrid images={images} onImageClick={setIndex} />
      <Lightbox
        open={index >= 0}
        index={index}
        close={() => setIndex(-1)}
        slides={images.map((image) => ({
          src: image.image_url,
          title: image.caption ?? undefined,
          description: image.description ?? undefined,
        }))}
        plugins={[Zoom, Captions, Counter, Thumbnails]}
        zoom={{ maxZoomPixelRatio: 3 }}
        thumbnails={{ width: 96, height: 72 }}
      />
    </>
  );
}
