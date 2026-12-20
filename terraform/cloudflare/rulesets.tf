# Zone rulesets, measured live via cf API on 2026-11-19.
# Only kind="zone" rulesets are managed here. The 4 kind="managed"
# rulesets (normalization, managed WAF free, DDoS L7, response
# firewall) are Cloudflare-operated and are NOT imported.
# Import ID format: "<zone_id>/<ruleset_id>".

# www -> apex 301. This is the long-unidentified source of the
# www->apex redirect noted in the 2026-11-17 plan.
# Live ruleset id: 59bd1b1b6bab449c99cc33dd39673d3e (version 1, 2024-09-11)
resource "cloudflare_ruleset" "dynamic_redirect" {
  zone_id = var.zone_id
  name    = "default"
  kind    = "zone"
  phase   = "http_request_dynamic_redirect"

  rules = [{
    ref         = "e5f50597ba534c5a9256a9f4d8006b73"
    description = "リダイレクト: www. to Root"
    expression  = "(http.request.full_uri wildcard r\"https://www.*\")"
    action      = "redirect"
    action_parameters = {
      from_value = {
        status_code           = 301
        preserve_query_string = false
        target_url = {
          expression = "wildcard_replace(http.request.full_uri, r\"https://www.*\", r\"https://$${1}\")"
        }
      }
    }
    enabled = true
  }]
}

# AI bot user-agent block, created by Cloudflare AI Audit.
# Live ruleset id: 563ef35385b34b2096c03a0dc28e0d59 (version 18, 2026-09-21)
resource "cloudflare_ruleset" "firewall_custom" {
  zone_id = var.zone_id
  name    = "default"
  kind    = "zone"
  phase   = "http_request_firewall_custom"

  rules = [{
    ref         = "6fa43b53d1d34ce3babf546ab36af96b"
    description = "AI Crawl Control - Block AI bots by User Agent"
    expression  = "(http.request.uri.path ne \"/robots.txt\") and ((http.user_agent contains \"Applebot\") or (http.user_agent contains \"archive.org_bot\") or (http.user_agent contains \"bingbot\") or (http.user_agent contains \"meta-externalfetcher\") or (http.user_agent contains \"Perplexity-User\") or (http.user_agent contains \"PerplexityBot\") or (http.user_agent contains \"ProRataInc\"))"
    action      = "block"
    enabled     = true
  }]
}
