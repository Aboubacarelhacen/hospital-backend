# JWT configuration for authentication
module JwtConfig
  # Secret key for encoding/decoding JWT tokens
  # In production, use: Rails.application.credentials.secret_key_base
  SECRET_KEY = Rails.env.production? ? Rails.application.credentials.secret_key_base : "medconnect_hub_development_secret_key_change_in_production"
  
  # Token expiration time (24 hours)
  EXPIRATION_TIME = 24.hours

  # Encode a payload into a JWT token
  def self.encode(payload, exp = EXPIRATION_TIME.from_now)
    payload[:exp] = exp.to_i
    JWT.encode(payload, SECRET_KEY)
  end

  # Decode a JWT token and return the payload
  def self.decode(token)
    return nil if token.nil?
    body = JWT.decode(token, SECRET_KEY)[0]
    HashWithIndifferentAccess.new(body)
  rescue JWT::DecodeError, JWT::ExpiredSignature => e
    nil
  end
end
