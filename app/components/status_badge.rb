# typed: strict
# frozen_string_literal: true

class Components::StatusBadge < Components::Base
  COLORS = { success: 'bg-success', failure: 'bg-danger', unfinished: 'bg-warning', neutral: 'bg-secondary' }.freeze #: Hash[Symbol, String]

  #: (outcome: Symbol, label: String) -> void
  def initialize(outcome:, label:)
    @outcome = outcome
    @label = label
  end

  #: -> void
  def view_template
    span(class: "badge status-badge #{COLORS[@outcome]}") { @label }
  end
end
