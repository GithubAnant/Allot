import "@fontsource-variable/newsreader/index.css";
import "@fontsource-variable/inter/index.css";
import "./site.css";

export const metadata = {
  title: "Allot — Know what’s left.",
  description: "See Claude, Codex and Cursor limits, reset times, token counts and estimated costs in your Mac menu bar.",
  icons: { icon: "/app-icon.png" },
  openGraph: { images: ["/sky.webp"] },
  metadataBase: new URL("https://allot-mac.vercel.app")
};

export default function Layout({ children }) {
  return <html lang="en"><body>{children}</body></html>;
}
