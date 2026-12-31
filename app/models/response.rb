# typed: strict
# frozen_string_literal: true

class Response < EspagoHistoryRecord
  belongs_to :request, optional: true

  scope :back_requests, -> { where(request_id: nil) }

  # Rack and Net::HTTP return bodies as binary strings, which the SQLite adapter refuses when they contain non-ASCII characters.
  normalizes :raw_body, with: ->(raw_body) { raw_body.dup.force_encoding(Encoding::UTF_8).scrub }

  #: -> EspagoClient::Model::Charge?
  def body
    json = raw_body
    return if http_error || json.nil?

    @body ||= EspagoClient::Model::Charge.parse(json) #: EspagoClient::Model::Charge?
  end

  #: -> String?
  def state
    http_error || body&.state
  end
end
