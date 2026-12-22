# frozen_string_literal: true
# typed: strict

require 'test_helper'

class DeleteEspagoClientJobTest < ActiveJob::TestCase
  test 'delete the client at Espago' do
    deletion = stub_delete_client.to_return(status: 204)

    DeleteEspagoClientJob.perform_now('cli_old')

    assert_requested deletion
  end

  test 'count a client Espago no longer has as deleted' do
    stub_delete_client.to_return(status: 404)

    assert_nothing_raised { DeleteEspagoClientJob.perform_now('cli_old') }
  end

  test 'raise, so that Sidekiq tries again, when Espago does not delete the client' do
    stub_delete_client.to_timeout.then.to_return(status: 500)

    2.times do
      assert_raises(Processor::Client::Delete::ClientNotDeleted) { DeleteEspagoClientJob.perform_now('cli_old') }
    end
  end

  private

  #: -> WebMock::RequestStub
  def stub_delete_client
    stub_request(:delete, 'https://sandbox.espago.com/api/clients/cli_old')
  end
end
