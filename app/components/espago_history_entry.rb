# typed: strict
# frozen_string_literal: true

class Components::EspagoHistoryEntry < Components::Base
  LOOKUP_ACTIONS = %w[check_charge find_charge find_refund].freeze #: Array[String]

  #: (request: ::Request?, response: ::Response?) -> void
  def initialize(request:, response:)
    @request = request
    @response = response
  end

  #: -> ActiveSupport::TimeWithZone
  def recorded_at
    entry = @request || @response #: as !nil
    entry.created_at
  end

  #: -> void
  def view_template
    details(class: 'espago-history-entry') do
      summary(class: lookup? ? 'text-body-secondary' : nil) do
        span { recorded_at.strftime('%b %e, %Y %H:%M:%S') }
        span { @request ? @request.action.humanize : 'Back request' }
        span { http_status }
        span { state_badge }
        span(class: 'espago-history-refund') { refund_result }
        i(class: 'bi bi-chevron-down')
      end
      messages
    end
  end

  private

  #: -> bool
  def lookup? = LOOKUP_ACTIONS.include?(@request&.action)

  #: -> String?
  def http_status
    return unless @request

    @response&.http_status&.to_s || 'No response'
  end

  #: -> void
  def state_badge
    state = @response&.state
    return unless state

    outcome = @response.http_error ? :neutral : ::Payment.outcome_of(state)
    render Components::StatusBadge.new(outcome:, label: state.humanize)
  end

  #: -> String?
  def refund_result
    return unless @request&.refund_charge?

    charge = @response&.body
    refund = charge&.last_refund
    return unless charge && refund

    "Refund #{refund.amount&.to_fs(:rounded, precision: 2)} #{charge.currency}: #{refund.state}"
  end

  #: -> void
  def messages
    request = @request
    if request
      p { code { "#{request.http_method.upcase} #{request.path}" } }
      json_body('Request body', request.raw_body)
    end
    json_body('Response body', @response&.raw_body)
  end

  #: (String title, String? raw_body) -> void
  def json_body(title, raw_body)
    h6 { title }
    if raw_body.present?
      pre { pretty(raw_body) }
    else
      p(class: 'text-body-secondary') { 'None' }
    end
  end

  #: (String raw_body) -> String
  def pretty(raw_body)
    JSON.pretty_generate(JSON.parse(raw_body))
  rescue JSON::ParserError
    raw_body
  end
end
