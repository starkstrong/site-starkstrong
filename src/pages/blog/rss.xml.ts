/* Stark Strong — feed RSS do blog (gerado no build). */
import type { APIRoute } from 'astro';
import { getPosts } from '../../lib/blog';

const SITE = 'https://starkstrong.com.br';

function escXml(s: string): string {
  return s.replace(/[<>&'"]/g, (c) =>
    ({ '<': '&lt;', '>': '&gt;', '&': '&amp;', "'": '&apos;', '"': '&quot;' }[c]!),
  );
}

export const GET: APIRoute = async () => {
  const posts = await getPosts();
  const items = posts
    .map((p) => {
      const url = SITE + p.url;
      const img = p.img.startsWith('http') ? p.img : SITE + p.img;
      return `    <item>
      <title>${escXml(p.title)}</title>
      <link>${url}</link>
      <guid isPermaLink="true">${url}</guid>
      <description>${escXml(p.metaDescription || p.excerpt)}</description>
      <pubDate>${new Date(p.publishedAt).toUTCString()}</pubDate>
      ${p.category ? `<category>${escXml(p.category.nome)}</category>` : ''}
      <enclosure url="${escXml(img)}" type="image/png" length="0" />
    </item>`;
    })
    .join('\n');

  const xml = `<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0" xmlns:atom="http://www.w3.org/2005/Atom">
  <channel>
    <title>Blog Stark Strong</title>
    <link>${SITE}/blog</link>
    <atom:link href="${SITE}/blog/rss.xml" rel="self" type="application/rss+xml" />
    <description>Guias, tecnologia e gestão para academias — pela Stark Strong, equipamentos de musculação profissional.</description>
    <language>pt-BR</language>
${items}
  </channel>
</rss>`;

  return new Response(xml, { headers: { 'Content-Type': 'application/rss+xml; charset=utf-8' } });
};
