import type { Metadata, Viewport } from "next";
import { Inter, Sora } from "next/font/google";
import { themeScript } from "@/components/theme";
import "./globals.css";

const inter = Inter({ subsets: ["latin"], variable: "--font-inter", display: "swap" });
const sora = Sora({ subsets: ["latin"], variable: "--font-sora", display: "swap", weight: ["500", "600", "700", "800"] });

export const metadata: Metadata = {
  metadataBase: new URL(process.env.NEXT_PUBLIC_APP_URL || "http://localhost:3000"),
  title: { default: "STUDYIA — Ton coach scolaire intelligent", template: "%s · STUDYIA" },
  description:
    "Un coach intelligent qui comprend ton niveau, tes objectifs et tes difficultés pour construire le programme de travail qui te correspond. Collège, lycée, université.",
  applicationName: "STUDYIA",
  openGraph: { title: "STUDYIA", description: "Ta réussite scolaire commence ici.", locale: "fr_FR", type: "website" },
  icons: { icon: "/icon.svg" },
};

export const viewport: Viewport = {
  themeColor: [
    { media: "(prefers-color-scheme: light)", color: "#f7f7fb" },
    { media: "(prefers-color-scheme: dark)", color: "#0a0a16" },
  ],
  width: "device-width",
  initialScale: 1,
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="fr" suppressHydrationWarning className={`${inter.variable} ${sora.variable}`}>
      <head>
        <script dangerouslySetInnerHTML={{ __html: themeScript }} />
      </head>
      <body className="min-h-dvh">{children}</body>
    </html>
  );
}
