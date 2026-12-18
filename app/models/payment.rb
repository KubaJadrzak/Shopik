# frozen_string_literal: true
# typed: strict

class Payment < ApplicationRecord
  CARD_SAVING_METHODS = %i[iframe secure_web_page iframe3].freeze #: Array[Symbol]
  DIRECT_CHARGE_METHODS = %w[iframe cit google_pay apple_pay].freeze #: Array[String]

  SUCCESSFUL_STATES = %w[executed reversed refunded].freeze #: Array[String]
  FAILED_STATES = [*EspagoClient::Model::Charge::DECLINED_STATES, 'refused'].freeze #: Array[String]

  SETTLEMENT_DELAY = 1.hour #: ActiveSupport::Duration

  belongs_to :order, touch: true
  belongs_to :card, optional: true, touch: true
  has_many :requests
  has_many :responses

  validate :prevent_duplicate_payment, on: :create

  before_create :generate_public_id

  delegate :user, to: :order

  # Any state Shopik doesn't know counts as unfinished, so that it never allows a second payment.
  scope :unfinished, -> { where.not(state: SUCCESSFUL_STATES + FAILED_STATES) }

  scope :should_be_checked, -> {
    unfinished.where.not(espago_charge_id: nil)
  }

  scope :should_be_resigned, -> {
    unfinished.where('updated_at < ?', 1.hour.ago)
  }

  enum :payment_method, %i[iframe secure_web_page iframe3 google_pay apple_pay cit]
  enum :cof, %i[storing]
  enum :kind, %i[sale]
  enum :espago_channel, %i[elavon_cc elavon_google_pay elavon_apple_pay]

  class << self
    #: (String? state) -> Symbol
    def outcome_of(state)
      if SUCCESSFUL_STATES.include?(state)
        :success
      elsif FAILED_STATES.include?(state)
        :failure
      else
        :unfinished
      end
    end
  end

  #: -> String
  def to_param
    public_id
  end

  #: -> Symbol
  def outcome = self.class.outcome_of(state)

  #: -> bool
  def successful? = outcome == :success

  #: -> bool
  def failed? = outcome == :failure

  #: -> bool
  def unfinished? = outcome == :unfinished

  #: -> bool
  def executed? = state == 'executed'

  #: -> bool
  def reversed? = state == 'reversed'

  #: -> bool
  def refunded? = state == 'refunded'

  #: -> bool
  def unconfirmed? = state == 'unconfirmed'

  #: -> bool
  def refused? = state == 'refused'

  # Sent to Espago as a finished charge, rather than as a page where the customer still has to pay.
  #: -> bool
  def direct_charge? = DIRECT_CHARGE_METHODS.include?(payment_method)

  #: -> bool
  def settled?
    executed_at = self.executed_at
    return false if executed_at.nil? || reversed?

    executed_at <= SETTLEMENT_DELAY.ago
  end

  #: -> bool
  def reversable? = executed? && !settled?

  #: -> bool
  def refundable? = executed? && settled?

  private

  #: -> void
  def prevent_duplicate_payment
    return unless Payment.where(order:).where.not(state: FAILED_STATES).exists?

    errors.add(:base, 'Cannot create new payment: order already has an unfinished or successful payment')
  end

  #: -> void
  def generate_public_id
    self.public_id = "pay_#{SecureRandom.uuid}"
  end
end
