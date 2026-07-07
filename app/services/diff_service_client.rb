require "faraday"
require "json"

# Client for the Go diff microservice.
# Calls POST /diff and returns a structured DiffResult.
class DiffServiceClient
  DEFAULT_URL = ENV.fetch("DIFF_SERVICE_URL", "http://localhost:8080")
  TIMEOUT_SECONDS = 10

  class DiffServiceError < StandardError; end
  class DiffServiceUnavailable < DiffServiceError; end

  def initialize(base_url: DEFAULT_URL)
    @conn = Faraday.new(url: base_url) do |f|
      f.request :json
      f.response :json
      f.options.timeout      = TIMEOUT_SECONDS
      f.options.open_timeout = 5
    end
  end

  # Compare two document text bodies.
  # Returns a hash with keys: clauses, variables, html_diff, summary
  def compare(doc_a:, doc_b:)
    response = @conn.post("/diff") do |req|
      req.body = { doc_a: doc_a, doc_b: doc_b }
    end

    raise DiffServiceError, "Diff service returned #{response.status}" unless response.success?

    response.body
  rescue Faraday::ConnectionFailed, Faraday::TimeoutError => e
    raise DiffServiceUnavailable, "Diff service unreachable: #{e.message}"
  end

  def healthy?
    response = @conn.get("/health")
    response.success? && response.body["status"] == "ok"
  rescue
    false
  end
end
