import type { MetadataRoute } from "next";

// Necesario con output: "export": el archivo se genera una sola vez al compilar.
export const dynamic = "force-static";

const SITE_URL = (process.env.NEXT_PUBLIC_SITE_URL ?? "http://localhost:3000").replace(/\/$/, "");

export default function robots(): MetadataRoute.Robots {
  // NEXT_PUBLIC_NOINDEX=1: publicación «escondida» (enlace directo, sin aparecer en buscadores).
  if (process.env.NEXT_PUBLIC_NOINDEX === "1") return { rules: { userAgent: "*", disallow: "/" } };
  return {
    rules: { userAgent: "*", allow: "/" },
    sitemap: `${SITE_URL}/sitemap.xml`,
  };
}
