# Rack 3 reads the RFC 7239 `Forwarded` header before `X-Forwarded-For`, and Rails 8.1
# raises an IP spoofing error when the two disagree. Proxies in front of EIXO
# (Traefik, nginx) send X-Forwarded-*, while `Forwarded` can come straight from the
# client, so only the X-Forwarded-* headers are trusted for the client IP, scheme,
# host and port, as before the upgrade. Rate limits then key on the real client IP.
Rack::Request.forwarded_priority = [:x_forwarded]
