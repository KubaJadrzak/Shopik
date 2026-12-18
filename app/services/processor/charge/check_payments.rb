# typed: strict
# frozen_string_literal: true

module Processor
  module Charge
    class CheckPayments
      #: (::Payment::PrivateRelation | ::Payment::PrivateAssociationRelation payments) -> void
      def initialize(payments)
        @payments = payments
      end

      #: -> void
      def process
        @payments.each { |payment| Check.new(payment).process }
      end
    end
  end
end
