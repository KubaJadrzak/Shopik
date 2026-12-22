# typed: strict
# frozen_string_literal: true

module Processor
  module Charge
    class CheckPayments
      MINIMUM_INTERVAL = 10.seconds #: ActiveSupport::Duration

      #: (::Payment::PrivateRelation | ::Payment::PrivateAssociationRelation payments) -> void
      def initialize(payments)
        @payments = payments
      end

      #: -> void
      def process
        @payments.where.not(id: recent_checks.select(:payment_id)).find_each do |payment|
          Rails.error.handle { Check.new(payment).process }
        end
      end

      private

      #: -> ::Response::PrivateRelation
      def recent_checks
        ::Response.joins(:request).where(
          http_error: nil,
          created_at: MINIMUM_INTERVAL.ago..,
          request:    { action: %i[check_charge find_charge] },
        )
      end
    end
  end
end
