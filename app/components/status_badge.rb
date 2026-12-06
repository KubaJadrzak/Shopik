# typed: strict
# frozen_string_literal: true

# A badge colored by how a payment-like state turned out.
class Components::StatusBadge < Components::Base
  # @param state is matched against the status lists to pick a color
  # @param label is the text shown in the badge
  #: (state: String?, label: String) -> void
  def initialize(state:, label:)
    @state = state
    @label = label
  end

  #: -> void
  def view_template
    span(class: "badge #{color} w-50") { @label }
  end

  private

  #: -> String
  def color
    state = @state
    if SUCCESS_STATUSES.include?(state)
      'bg-success'
    elsif REJECTED_STATUSES.include?(state)
      'bg-danger'
    elsif AWAITING_STATUSES.include?(state)
      'bg-warning'
    else
      'bg-secondary'
    end
  end
end
