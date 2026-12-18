# typed: strict
# frozen_string_literal: true

module Processor
  module Charge
    class CheckUnfinished
      #: (::Payment::PrivateRelation | ::Payment::PrivateAssociationRelation | ::Payment::PrivateCollectionProxy payments) -> void
      def initialize(payments)
        @payments = payments
      end

      #: -> void
      def process
        @payments.should_be_checked.each { |payment| Check.new(payment).process }
      end
    end
  end
end
