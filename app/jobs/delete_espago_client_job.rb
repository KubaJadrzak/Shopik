# typed: strict
# frozen_string_literal: true

class DeleteEspagoClientJob < ApplicationJob
  queue_as :default

  # Nothing is rescued here, so that Sidekiq retries until Espago confirms the client is gone.
  #: (String client_id) -> void
  def perform(client_id)
    ::Processor::Client::Delete.new(client_id).process
  end
end
