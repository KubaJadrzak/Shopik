# typed: strict
# frozen_string_literal: true

class Payment < ApplicationRecord
  belongs_to :order
  belongs_to :card, optional: true, touch: true

  validate :prevent_duplicate_payment

  before_create :generate_public_id

  delegate :user, to: :order

  scope :should_be_finalized, -> {
    where(state: 'executed').where('updated_at < ?', 1.hour.ago)
  }

  scope :should_be_checked, -> {
    awaiting.where.not(espago_payment_id: nil)
  }

  scope :should_be_resigned, -> {
    awaiting.where('updated_at < ?', 1.hour.ago)
  }

  enum :payment_method, %i[iframe secure_web_page iframe3 google_pay apple_pay cit]
  enum :cof, %i[storing unscheduled]
  enum :kind, %i[sale]
  enum :espago_channel, %i[elavon_cc elavon_google_pay elavon_apple_pay]

  scope :successful, -> { where(state: SUCCESS_STATUSES) }
  scope :failed, -> { where(state: REJECTED_STATUSES) }
  scope :pending, -> { where(state: PENDING_STATUSES) }
  scope :awaiting, -> { where(state: AWAITING_STATUSES) }
  scope :uncertain, -> { where(state: UNCERTAIN_STATUSES) }

  #: -> String
  def to_param
    public_id
  end

  #: -> bool
  def pending?
    PENDING_STATUSES.include?(state)
  end

  #: -> bool
  def uncertain?
    UNCERTAIN_STATUSES.include?(state)
  end

  #: -> bool
  def awaiting?
    AWAITING_STATUSES.include?(state)
  end

  #: -> bool
  def successful?
    SUCCESS_STATUSES.include?(state)
  end

  #: -> bool
  def retryable?
    !successful? && !awaiting? && !refunded?
  end

  #: -> bool
  def reversable?
    state == 'executed'
  end

  #: -> bool
  def refundable?
    state == 'finalized'
  end

  #: -> bool
  def reversed?
    state == 'reversed'
  end

  #: -> bool
  def refunded?
    state == 'refunded'
  end

  #: -> Symbol
  def simplified_state
    return :success if SUCCESS_STATUSES.include?(state)
    return :rejected if REJECTED_STATUSES.include?(state)
    return :uncertain if UNCERTAIN_STATUSES.include?(state)
    return :pending if PENDING_STATUSES.include?(state)
    return :awaiting if AWAITING_STATUSES.include?(state)

    :failed
  end

  #: -> String?
  def json_response
    raw_response = response
    return unless raw_response

    ::JSON.parse(raw_response)
  end

  private

  #: -> void
  def prevent_duplicate_payment
    return unless order_id?

    return unless Payment.where(order:).awaiting.exists? ||
                  Payment.where(order:).successful.exists?

    errors.add(:base, 'Cannot create new payment: order already has an awaiting or successful payment')
  end

  #: -> void
  def generate_public_id
    self.public_id = "pay_#{SecureRandom.uuid}"
  end
end
