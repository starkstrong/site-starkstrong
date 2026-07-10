// @ts-check
import { defineConfig } from 'astro/config';
import icon from 'astro-icon';
import sitemap from '@astrojs/sitemap';

// Stark Strong — loja por orçamento. Protótipo estático (sem backend).
export default defineConfig({
  site: 'https://starkstrong.com.br',
  // URLs antigas de categoria do blog -> novo formato /blog/<slug>
  redirects: { '/blog/categoria/[slug]': '/blog/[slug]' },
  integrations: [
    icon(),
    sitemap({
      // páginas sem valor para indexação ficam fora do sitemap
      filter: (page) => !page.includes('/admin') && !page.includes('/blog/busca'),
    }),
  ],
});
