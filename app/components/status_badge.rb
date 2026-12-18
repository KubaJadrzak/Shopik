# typed: strict
# frozen_string_literal: true

# A badge colored by how something turned out.
class Components::StatusBadge < Components::Base
  COLORS = { success: 'bg-success', failure: 'bg-danger', unfinished: 'bg-warning', neutral: 'bg-secondary' }.freeze #: Hash[Symbol, String]

  # @param outcome is one of the keys of COLORS
  # @param label is the text shown in the badge
  #: (outcome: Symbol, label: String) -> void
  def initialize(outcome:, label:)
    @outcome = outcome
    @label = label
  end

  #: -> void
  def view_template
    span(class: "badge #{COLORS[@outcome]} w-50") { @label }
  end
end
