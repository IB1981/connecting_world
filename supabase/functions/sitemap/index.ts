import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

serve(async (req) => {
  // 1. Connexion à Supabase
  const supabase = createClient(
    Deno.env.get('SUPABASE_URL') ?? '',
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? ''
  );

  // 2. Récupération des données avec gestion de la variable error
  const { data: posts, error } = await supabase
    .from('posts')
    .select('id, date_creation');

  // 3. Construction de la chaîne XML avec le domaine officiel www.connectingworld.ci
  let sitemapXml = `<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
  <url>
    <loc>https://www.connectingworld.ci/</loc>
    <changefreq>daily</changefreq>
    <priority>1.0</priority>
  </url>`;

  if (posts && !error) {
    posts.forEach((post) => {
      // Formatage de la date en ISO (ex: 2026-08-10)
      const lastModDate = post.date_creation 
        ? new Date(post.date_creation).toISOString().split('T')[0]
        : new Date().toISOString().split('T')[0];

      sitemapXml += `
  <url>
    <loc>https://www.connectingworld.ci/details/${post.id}</loc>
    <lastmod>${lastModDate}</lastmod>
    <changefreq>weekly</changefreq>
    <priority>0.8</priority>
  </url>`;
    });
  }

  sitemapXml += `\n</urlset>`;

  // 4. Renvoi de la réponse XML
  return new Response(sitemapXml, {
    headers: {
      'Content-Type': 'application/xml; charset=utf-8',
      'Access-Control-Allow-Origin': '*',
      'Cache-Control': 'public, max-age=3600',
    },
    status: 200,
  });
});