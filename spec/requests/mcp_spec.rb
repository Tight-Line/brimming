# frozen_string_literal: true

require "rails_helper"

RSpec.describe "MCP (Model Context Protocol)" do
  let(:space) { create(:space, description: "Test space for questions") }
  let(:user) { create(:user) }
  let(:api_token) { create(:api_token, user: user) }
  let(:session_id) { create_mcp_session(user) }

  # Helper to create a valid MCP session bound to a user
  def create_mcp_session(session_user)
    id = SecureRandom.uuid
    Rails.cache.write("mcp_session:#{id}", session_user.id, expires_in: 1.hour)
    id
  end

  let(:base_headers) do
    {
      "Content-Type" => "application/json",
      "Accept" => "application/json, text/event-stream",
      "MCP-Protocol-Version" => "2025-06-18"
    }
  end

  let(:json_headers) do
    base_headers.merge("Authorization" => "Bearer #{api_token.token}")
  end

  let(:authenticated_headers) do
    json_headers.merge("Mcp-Session-Id" => session_id)
  end

  def jsonrpc_request(method, params = {}, id: 1)
    { jsonrpc: "2.0", id: id, method: method, params: params }
  end

  describe "POST /mcp" do
    describe "initialize handshake" do
      it "returns server info and creates session" do
        post "/mcp",
             params: jsonrpc_request("initialize", {
               protocolVersion: "2025-06-18",
               capabilities: {},
               clientInfo: { name: "TestClient", version: "1.0.0" }
             }).to_json,
             headers: json_headers

        expect(response).to have_http_status(:ok)
        expect(response.headers["Mcp-Session-Id"]).to be_present

        json = response.parsed_body
        expect(json["jsonrpc"]).to eq("2.0")
        expect(json["id"]).to eq(1)
        expect(json["result"]["protocolVersion"]).to eq("2025-06-18")
        expect(json["result"]["serverInfo"]["name"]).to eq("brimming")
        expect(json["result"]["capabilities"]["tools"]).to be_present
      end
    end

    describe "ping" do
      it "responds to ping requests" do
        post "/mcp",
             params: jsonrpc_request("ping").to_json,
             headers: authenticated_headers

        expect(response).to have_http_status(:ok)
        json = response.parsed_body
        expect(json["result"]).to eq({})
      end
    end

    describe "tools/list" do
      it "returns all available tools" do
        post "/mcp",
             params: jsonrpc_request("tools/list").to_json,
             headers: authenticated_headers

        expect(response).to have_http_status(:ok)
        json = response.parsed_body
        tools = json["result"]["tools"]

        expect(tools).to be_an(Array)
        expect(tools.length).to eq(9)

        tool_names = tools.map { |t| t["name"] }
        expect(tool_names).to include(
          "list_spaces", "retrieve", "ask", "search",
          "get_question", "get_article", "list_tags",
          "list_questions", "list_articles"
        )

        # Each tool should have name, description, and inputSchema
        tools.each do |tool|
          expect(tool["name"]).to be_present
          expect(tool["description"]).to be_present
          expect(tool["inputSchema"]).to be_a(Hash)
        end
      end
    end

    describe "tools/call" do
      describe "list_spaces" do
        it "returns all spaces" do
          space # create it
          other_space = create(:space, name: "Other Space")

          post "/mcp",
               params: jsonrpc_request("tools/call", {
                 name: "list_spaces",
                 arguments: {}
               }).to_json,
               headers: authenticated_headers

          expect(response).to have_http_status(:ok)
          json = response.parsed_body
          expect(json["result"]["isError"]).to be false

          content = JSON.parse(json["result"]["content"].first["text"])
          expect(content["spaces"].length).to eq(2)
          expect(content["spaces"].map { |s| s["name"] }).to include(space.name, other_space.name)
        end

        it "includes counts when requested" do
          create(:question, space: space, user: user)
          create(:article, spaces: [ space ], user: user)

          post "/mcp",
               params: jsonrpc_request("tools/call", {
                 name: "list_spaces",
                 arguments: { include_counts: true }
               }).to_json,
               headers: authenticated_headers

          json = response.parsed_body
          content = JSON.parse(json["result"]["content"].first["text"])
          space_data = content["spaces"].find { |s| s["id"] == space.id }

          expect(space_data["question_count"]).to eq(1)
          expect(space_data["article_count"]).to eq(1)
        end
      end

      describe "get_question" do
        it "returns question with answers and comments" do
          question = create(:question, space: space, user: user, title: "Test Question")
          answer = create(:answer, question: question, user: user)
          create(:comment, commentable: question, user: user, body: "Question comment")
          create(:comment, commentable: answer, user: user, body: "Answer comment")

          post "/mcp",
               params: jsonrpc_request("tools/call", {
                 name: "get_question",
                 arguments: { slug: question.slug }
               }).to_json,
               headers: authenticated_headers

          expect(response).to have_http_status(:ok)
          json = response.parsed_body
          expect(json["result"]["isError"]).to be false

          content = JSON.parse(json["result"]["content"].first["text"])
          expect(content["question"]["title"]).to eq("Test Question")
          expect(content["question"]["path"]).to eq("/questions/#{question.slug}")
          expect(content["question"]["url"]).to include("/questions/#{question.slug}")
          expect(content["question"]["space"]["id"]).to eq(space.id)
          expect(content["answers"].length).to eq(1)
          expect(content["comments"].length).to eq(1)
          expect(content["answers"].first["comments"].length).to eq(1)
        end

        it "returns error for unknown question" do
          post "/mcp",
               params: jsonrpc_request("tools/call", {
                 name: "get_question",
                 arguments: { slug: "nonexistent" }
               }).to_json,
               headers: authenticated_headers

          json = response.parsed_body
          expect(json["result"]["isError"]).to be true
          expect(json["result"]["content"].first["text"]).to include("not found")
        end
      end

      describe "get_article" do
        it "returns article with full content" do
          article = create(:article, spaces: [ space ], user: user, title: "Test Article")

          post "/mcp",
               params: jsonrpc_request("tools/call", {
                 name: "get_article",
                 arguments: { slug: article.slug }
               }).to_json,
               headers: authenticated_headers

          expect(response).to have_http_status(:ok)
          json = response.parsed_body
          expect(json["result"]["isError"]).to be false

          content = JSON.parse(json["result"]["content"].first["text"])
          expect(content["article"]["title"]).to eq("Test Article")
          expect(content["article"]["path"]).to eq("/articles/#{article.slug}")
          expect(content["article"]["spaces"].first["id"]).to eq(space.id)
        end
      end

      describe "list_questions" do
        it "returns paginated questions" do
          questions = create_list(:question, 3, space: space, user: user)

          post "/mcp",
               params: jsonrpc_request("tools/call", {
                 name: "list_questions",
                 arguments: { per_page: 2 }
               }).to_json,
               headers: authenticated_headers

          json = response.parsed_body
          content = JSON.parse(json["result"]["content"].first["text"])

          expect(content["results"].length).to eq(2)
          expect(content["total"]).to eq(3)
          expect(content["total_pages"]).to eq(2)
        end

        it "filters by space_ids" do
          other_space = create(:space)
          create(:question, space: space, user: user)
          create(:question, space: other_space, user: user)

          post "/mcp",
               params: jsonrpc_request("tools/call", {
                 name: "list_questions",
                 arguments: { space_ids: [ space.id ] }
               }).to_json,
               headers: authenticated_headers

          json = response.parsed_body
          content = JSON.parse(json["result"]["content"].first["text"])

          expect(content["results"].length).to eq(1)
          expect(content["results"].first["space"]["id"]).to eq(space.id)
        end

        it "filters by tag" do
          tag = create(:tag, space: space, name: "ruby")
          tagged = create(:question, space: space, user: user, tags: [ tag ])
          create(:question, space: space, user: user)

          post "/mcp",
               params: jsonrpc_request("tools/call", {
                 name: "list_questions",
                 arguments: { tag: "ruby" }
               }).to_json,
               headers: authenticated_headers

          json = response.parsed_body
          content = JSON.parse(json["result"]["content"].first["text"])

          expect(content["results"].length).to eq(1)
          expect(content["results"].first["id"]).to eq(tagged.id)
        end
      end

      describe "list_articles" do
        it "returns paginated articles" do
          create_list(:article, 3, spaces: [ space ], user: user)

          post "/mcp",
               params: jsonrpc_request("tools/call", {
                 name: "list_articles",
                 arguments: { per_page: 2 }
               }).to_json,
               headers: authenticated_headers

          json = response.parsed_body
          content = JSON.parse(json["result"]["content"].first["text"])

          expect(content["articles"].length).to eq(2)
          expect(content["total"]).to eq(3)
        end

        it "filters by content_type" do
          create(:article, spaces: [ space ], user: user, content_type: :markdown)
          create(:article, spaces: [ space ], user: user, content_type: :pdf)

          post "/mcp",
               params: jsonrpc_request("tools/call", {
                 name: "list_articles",
                 arguments: { content_type: "markdown" }
               }).to_json,
               headers: authenticated_headers

          json = response.parsed_body
          content = JSON.parse(json["result"]["content"].first["text"])

          expect(content["articles"].length).to eq(1)
          expect(content["articles"].first["content_type"]).to eq("markdown")
        end
      end

      describe "list_tags" do
        it "returns tags with question counts" do
          tag1 = create(:tag, space: space, name: "ruby")
          tag2 = create(:tag, space: space, name: "rails")
          create(:question, space: space, user: user, tags: [ tag1, tag2 ])
          create(:question, space: space, user: user, tags: [ tag1 ])

          post "/mcp",
               params: jsonrpc_request("tools/call", {
                 name: "list_tags",
                 arguments: {}
               }).to_json,
               headers: authenticated_headers

          json = response.parsed_body
          content = JSON.parse(json["result"]["content"].first["text"])

          ruby_tag = content["tags"].find { |t| t["name"] == "ruby" }
          rails_tag = content["tags"].find { |t| t["name"] == "rails" }

          expect(ruby_tag["question_count"]).to eq(2)
          expect(rails_tag["question_count"]).to eq(1)
        end
      end

      describe "unknown tool" do
        it "returns method not found error" do
          post "/mcp",
               params: jsonrpc_request("tools/call", {
                 name: "nonexistent_tool",
                 arguments: {}
               }).to_json,
               headers: authenticated_headers

          json = response.parsed_body
          expect(json["error"]["code"]).to eq(-32601)
          expect(json["error"]["message"]).to include("Unknown tool")
        end
      end
    end

    describe "error handling" do
      it "returns parse error for invalid JSON" do
        post "/mcp",
             params: "not valid json",
             headers: authenticated_headers

        json = response.parsed_body
        expect(json["error"]["code"]).to eq(-32700)
      end

      it "returns invalid request for missing method" do
        post "/mcp",
             params: { jsonrpc: "2.0", id: 1 }.to_json,
             headers: authenticated_headers

        json = response.parsed_body
        expect(json["error"]["code"]).to eq(-32600)
      end

      it "returns method not found for unknown method" do
        post "/mcp",
             params: jsonrpc_request("unknown/method").to_json,
             headers: authenticated_headers

        json = response.parsed_body
        expect(json["error"]["code"]).to eq(-32601)
      end
    end

    describe "session validation" do
      it "requires session ID for non-initialize requests" do
        post "/mcp",
             params: jsonrpc_request("tools/list").to_json,
             headers: json_headers # No session ID

        expect(response).to have_http_status(:bad_request)
        json = response.parsed_body
        expect(json["error"]).to include("Mcp-Session-Id")
      end

      it "allows initialize without session ID" do
        post "/mcp",
             params: jsonrpc_request("initialize", {
               protocolVersion: "2025-06-18",
               capabilities: {},
               clientInfo: { name: "Test" }
             }).to_json,
             headers: json_headers

        expect(response).to have_http_status(:ok)
      end

      it "rejects invalid session IDs" do
        headers = json_headers.merge("Mcp-Session-Id" => "nonexistent-session")

        post "/mcp",
             params: jsonrpc_request("tools/list").to_json,
             headers: headers

        expect(response).to have_http_status(:forbidden)
        json = response.parsed_body
        expect(json["error"]).to include("Invalid session")
      end

      it "prevents session hijacking - rejects other user's session" do
        other_user = create(:user)
        other_session = create_mcp_session(other_user)

        # Try to use other_user's session with our token
        headers = json_headers.merge("Mcp-Session-Id" => other_session)

        post "/mcp",
             params: jsonrpc_request("tools/list").to_json,
             headers: headers

        expect(response).to have_http_status(:forbidden)
        json = response.parsed_body
        expect(json["error"]).to include("Invalid session")
      end

      it "binds new sessions to the authenticated user" do
        post "/mcp",
             params: jsonrpc_request("initialize", {
               protocolVersion: "2025-06-18",
               capabilities: {},
               clientInfo: { name: "Test" }
             }).to_json,
             headers: json_headers

        expect(response).to have_http_status(:ok)
        new_session_id = response.headers["Mcp-Session-Id"]

        # Verify session is bound to user
        expect(Mcp::Dispatcher.valid_session?(new_session_id, user)).to be true

        # Verify session is NOT valid for other users
        other_user = create(:user)
        expect(Mcp::Dispatcher.valid_session?(new_session_id, other_user)).to be false
      end
    end

    describe "API token authentication" do
      it "requires Authorization header" do
        post "/mcp",
             params: jsonrpc_request("initialize", {
               protocolVersion: "2025-06-18",
               capabilities: {},
               clientInfo: { name: "Test" }
             }).to_json,
             headers: base_headers # No Authorization

        expect(response).to have_http_status(:unauthorized)
        json = response.parsed_body
        expect(json["error"]).to include("Authorization")
      end

      it "rejects invalid tokens" do
        headers = base_headers.merge("Authorization" => "Bearer invalid_token")

        post "/mcp",
             params: jsonrpc_request("initialize", {
               protocolVersion: "2025-06-18",
               capabilities: {},
               clientInfo: { name: "Test" }
             }).to_json,
             headers: headers

        expect(response).to have_http_status(:unauthorized)
        json = response.parsed_body
        expect(json["error"]).to include("Invalid")
      end

      it "rejects expired tokens" do
        expired_token = create(:api_token, :expired, user: user)
        headers = base_headers.merge("Authorization" => "Bearer #{expired_token.token}")

        post "/mcp",
             params: jsonrpc_request("initialize", {
               protocolVersion: "2025-06-18",
               capabilities: {},
               clientInfo: { name: "Test" }
             }).to_json,
             headers: headers

        expect(response).to have_http_status(:unauthorized)
      end

      it "updates last_used_at on successful authentication" do
        expect(api_token.last_used_at).to be_nil

        post "/mcp",
             params: jsonrpc_request("initialize", {
               protocolVersion: "2025-06-18",
               capabilities: {},
               clientInfo: { name: "Test" }
             }).to_json,
             headers: json_headers

        expect(response).to have_http_status(:ok)
        expect(api_token.reload.last_used_at).to be_present
      end
    end
  end

  describe "DELETE /mcp" do
    it "terminates session" do
      delete "/mcp", headers: authenticated_headers

      expect(response).to have_http_status(:no_content)
    end
  end

  describe "origin validation" do
    it "rejects requests from untrusted origins" do
      headers = authenticated_headers.merge("Origin" => "https://evil.com")

      post "/mcp",
           params: jsonrpc_request("tools/list").to_json,
           headers: headers

      expect(response).to have_http_status(:forbidden)
    end

    it "allows requests from localhost" do
      headers = authenticated_headers.merge("Origin" => "http://localhost:3000")

      post "/mcp",
           params: jsonrpc_request("tools/list").to_json,
           headers: headers

      expect(response).to have_http_status(:ok)
    end
  end
end
