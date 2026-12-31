# typed: strict
# frozen_string_literal: true

class Components::EspagoHistory < Components::Base
  #: (payment: ::Payment) -> void
  def initialize(payment:)
    @payment = payment
  end

  #: -> void
  def view_template
    div(class: 'card shadow mt-4 mb-4') do
      div(class: 'card-body') do
        h5(class: 'card-title mb-4') { 'Espago History' }
        if entries.empty?
          p(class: 'mb-0') { 'No requests yet' }
        else
          entries.each { |entry| render entry }
        end
      end
    end
  end

  private

  #: -> Array[Components::EspagoHistoryEntry]
  def entries
    @entries ||= (request_entries + back_request_entries).sort_by(&:recorded_at) #: Array[Components::EspagoHistoryEntry]?
  end

  #: -> Array[Components::EspagoHistoryEntry]
  def request_entries
    @payment.requests.includes(:response).map do |request|
      Components::EspagoHistoryEntry.new(request:, response: request.response)
    end
  end

  #: -> Array[Components::EspagoHistoryEntry]
  def back_request_entries
    @payment.responses.back_requests.map do |response|
      Components::EspagoHistoryEntry.new(request: nil, response:)
    end
  end
end
