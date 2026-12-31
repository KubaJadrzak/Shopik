# frozen_string_literal: true
# typed: strict

require 'test_helper'

class DeleteEspagoClientJobTest < ActiveJob::TestCase
  test 'delete the client at Espago' do
    deletion = stub_request(:delete, 'https://sandbox.espago.com/api/clients/cli_old').to_return(status: 204)

    DeleteEspagoClientJob.perform_now('cli_old')

    assert_requested deletion
  end

  test 'count a client Espago no longer has as deleted' do
    stub_request(:delete, 'https://sandbox.espago.com/api/clients/cli_old').to_return(status: 404)

    assert_nothing_raised { DeleteEspagoClientJob.perform_now('cli_old') }
  end

  test 'keep the client when the change that replaced it is rolled back' do
    Card.transaction do
      DeleteEspagoClientJob.perform_later('cli_old')
      raise ActiveRecord::Rollback
    end

    assert_no_enqueued_jobs
  end

  test 'raise, so that Sidekiq tries again, when Espago does not delete the client' do
    stub_request(:delete, 'https://sandbox.espago.com/api/clients/cli_old').to_timeout.then.to_return(status: 500)

    2.times do
      assert_raises(Processor::Client::Delete::ClientNotDeleted) { DeleteEspagoClientJob.perform_now('cli_old') }
    end
  end
end
