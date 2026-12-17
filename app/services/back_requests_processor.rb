# typed: strict
# frozen_string_literal: true

class BackRequestsProcessor
  #: (EspagoClient::BackRequest) -> void
  def initialize(back_request)
    @back_request = back_request
  end

  #: -> void
  def process
    subject = find_subject

    return unless subject

    case subject
    when ::Payment
      ::PaymentProcessor::StateManager.new(subject, @back_request).process
    when ::SavedPaymentMethod
    end
  end

  #: -> (::Payment | ::SavedPaymentMethod)?
  def find_subject
    uuid = @back_request.body.description

    return unless uuid.present?

    if uuid.starts_with?('pay')
      ::Payment.find_by(uuid: uuid)
    elsif uuid.starts_with?('sav')
      ::SavedPaymentMethod.find_by(uuid: uuid)
    end
  end
end
