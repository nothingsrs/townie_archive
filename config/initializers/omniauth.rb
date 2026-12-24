# Signing in with Discord. The keys live in the encrypted credentials, under discord:.
# Google can be added later the same way, with its own provider line.
Rails.application.config.middleware.use OmniAuth::Builder do
  discord = Rails.application.credentials.discord || {}
  provider :discord, discord[:client_id], discord[:client_secret], scope: "identify email"
end

# A cancelled or failed login goes to /auth/failure instead of showing an error page
OmniAuth.config.on_failure = proc { |env| OmniAuth::FailureEndpoint.new(env).redirect_to_failure }
OmniAuth.config.logger = Rails.logger
