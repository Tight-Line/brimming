# frozen_string_literal: true

# =============================================================================
# Spaces
# =============================================================================
puts "Creating spaces..."

spaces_data = [
  # =============================================================================
  # Technical Spaces
  # =============================================================================
  {
    name: "Ruby on Rails",
    slug: "ruby-on-rails",
    description: "Ruby on Rails web framework questions: ActiveRecord queries and associations, ActionController request handling, " \
                 "ActionMailer configuration, Rails routing, Turbo/Hotwire integration, background jobs with Sidekiq, " \
                 "Rails upgrades, gem compatibility, and Rails-specific best practices. " \
                 "Use this space for Rails framework questions, not general Ruby language questions."
  },
  {
    name: "JavaScript",
    slug: "javascript",
    description: "JavaScript and TypeScript programming: ES6+ features, async/await patterns, Promises, DOM manipulation, " \
                 "browser APIs, Node.js runtime, npm/yarn package management, bundlers (Webpack, Vite, esbuild), " \
                 "and popular frameworks like React, Vue, and Angular. " \
                 "Includes frontend build tooling and JavaScript testing frameworks (Jest, Vitest, Playwright)."
  },
  {
    name: "Python",
    slug: "python",
    description: "Python programming language: Django and Flask web frameworks, FastAPI, data science libraries " \
                 "(pandas, numpy, scikit-learn), virtual environments, pip/poetry package management, type hints, " \
                 "async programming with asyncio, and Pythonic idioms. " \
                 "For ML model training and inference, see the Machine Learning space instead."
  },
  {
    name: "DevOps",
    slug: "devops",
    description: "Infrastructure and deployment: CI/CD pipelines (GitHub Actions, GitLab CI, Jenkins), " \
                 "Docker containerization, Kubernetes orchestration, Helm charts, Terraform/Pulumi IaC, " \
                 "cloud platforms (AWS, GCP, Azure), monitoring (Prometheus, Grafana, Datadog), " \
                 "logging (ELK stack, Loki), and GitOps workflows. " \
                 "Includes deployment strategies, environment configuration, and infrastructure troubleshooting."
  },
  {
    name: "Databases",
    slug: "databases",
    description: "Database systems and data modeling: PostgreSQL, MySQL, SQLite for relational databases; " \
                 "Redis, MongoDB, DynamoDB for NoSQL; query optimization and indexing strategies; " \
                 "schema design and migrations; connection pooling; replication and sharding; " \
                 "backup and recovery procedures. " \
                 "Use this for database-specific questions, not ORM questions (those belong in the relevant framework space)."
  },
  {
    name: "Security",
    slug: "security",
    description: "Application and infrastructure security: authentication protocols (OAuth, OIDC, SAML, LDAP), " \
                 "authorization patterns (RBAC, ABAC), secure coding practices (OWASP Top 10), " \
                 "secrets management (Vault, AWS Secrets Manager), SSL/TLS configuration, " \
                 "vulnerability scanning, penetration testing, security compliance (SOC2, HIPAA), " \
                 "and incident response procedures. " \
                 "For company security policies (badge access, etc.), see Building & Facilities instead."
  },
  {
    name: "Architecture",
    slug: "architecture",
    description: "Software architecture and system design: microservices vs monolith trade-offs, " \
                 "API design (REST, GraphQL, gRPC), event-driven architecture, message queues (Kafka, RabbitMQ), " \
                 "caching strategies, domain-driven design, CQRS/Event Sourcing patterns, " \
                 "scalability and high availability, distributed systems concepts, and technical decision records. " \
                 "Use for architectural discussions that span multiple technologies or teams."
  },
  {
    name: "Testing",
    slug: "testing",
    description: "Software testing strategies and tools: unit testing, integration testing, end-to-end testing, " \
                 "test-driven development (TDD), behavior-driven development (BDD), " \
                 "testing frameworks (RSpec, pytest, Jest, Cypress, Playwright), " \
                 "mocking and stubbing, test coverage, CI test pipelines, flaky test debugging, " \
                 "and quality assurance processes. " \
                 "For framework-specific testing (e.g., Rails request specs), the framework space may be more relevant."
  },
  # Empty spaces (no questions yet)
  {
    name: "Rust",
    slug: "rust",
    description: "Rust programming language: ownership and borrowing, lifetimes, the borrow checker, " \
                 "async Rust with Tokio, error handling with Result/Option, traits and generics, " \
                 "Cargo package management, FFI and unsafe code, WebAssembly compilation, " \
                 "and systems programming patterns. " \
                 "This space is newly created and accepting questions."
  },
  {
    name: "Go",
    slug: "go",
    description: "Go (Golang) programming: goroutines and channels, concurrency patterns, " \
                 "the Go standard library, interface-based design, error handling idioms, " \
                 "Go modules and versioning, cross-compilation, profiling and optimization, " \
                 "and building CLI tools and microservices. " \
                 "This space is newly created and accepting questions."
  },
  {
    name: "Machine Learning",
    slug: "machine-learning",
    description: "Machine learning and AI: model training and evaluation, neural network architectures, " \
                 "PyTorch and TensorFlow frameworks, LLMs and prompt engineering, RAG pipelines, " \
                 "embeddings and vector databases, MLOps and model deployment, " \
                 "data preprocessing and feature engineering, hyperparameter tuning, " \
                 "and AI/ML best practices. " \
                 "For general Python questions, use the Python space instead."
  },
  {
    name: "Mobile Development",
    slug: "mobile-development",
    description: "Mobile application development: iOS with Swift/SwiftUI, Android with Kotlin/Jetpack Compose, " \
                 "cross-platform frameworks (React Native, Flutter), mobile CI/CD, " \
                 "app store submission and review processes, push notifications, " \
                 "mobile-specific UX patterns, offline functionality, and mobile performance optimization. " \
                 "This space is newly created and accepting questions."
  },
  # =============================================================================
  # Business/Non-Technical Spaces
  # =============================================================================
  {
    name: "Human Resources",
    slug: "human-resources",
    description: "Company HR policies and employee matters: benefits enrollment (health, dental, 401k), " \
                 "PTO requests and leave policies, onboarding procedures for new hires, " \
                 "performance review process and timelines, compensation and promotion guidelines, " \
                 "workplace conduct policies, harassment reporting, employee handbook questions, " \
                 "and HR contact information. " \
                 "For general career advice or industry practices, consult external resources instead."
  },
  {
    name: "Building & Facilities",
    slug: "facilities",
    description: "Office facilities and building operations: security badge access and replacements, " \
                 "desk and office assignments, HVAC and temperature issues, building maintenance requests, " \
                 "after-hours building access, fire safety and emergency procedures, " \
                 "accessibility accommodations, cleaning and janitorial services, " \
                 "and facilities contact information. " \
                 "For parking and commuting, see the Parking & Commuting space."
  },
  {
    name: "Parking & Commuting",
    slug: "parking",
    description: "Parking and transportation: parking permit applications and renewals, garage access cards, " \
                 "visitor parking procedures, commuter benefits and transit subsidies, " \
                 "bike storage and shower facilities, carpool and vanpool programs, " \
                 "electric vehicle charging stations, and parking enforcement policies. " \
                 "For building access and security badges, see Building & Facilities."
  },
  {
    name: "Travel & Expenses",
    slug: "travel",
    description: "Business travel and expense management: travel booking procedures and preferred vendors, " \
                 "expense report submission (Concur, Expensify, etc.), per diem rates by location, " \
                 "corporate credit card policies, reimbursement timelines, " \
                 "travel approval workflows, international travel requirements (visas, vaccinations), " \
                 "and travel safety guidelines. " \
                 "For company financial policies beyond travel, see Finance & Accounting."
  },
  {
    name: "Product Management",
    slug: "product-management",
    description: "Product strategy and management: product roadmap planning and prioritization, " \
                 "feature request processes, user research and customer feedback, " \
                 "product requirements documents (PRDs), success metrics and KPIs, " \
                 "competitive analysis, product launch checklists, stakeholder communication, " \
                 "and cross-functional collaboration with engineering and design. " \
                 "For project execution and timelines, see Project Management."
  },
  {
    name: "Project Management",
    slug: "project-management",
    description: "Project planning and execution: Agile and Scrum methodologies, sprint planning and retrospectives, " \
                 "Jira/Asana/Linear workflow best practices, resource allocation and capacity planning, " \
                 "project status reporting, risk management, dependency tracking, " \
                 "cross-team coordination, and delivery timeline management. " \
                 "For product strategy and what to build, see Product Management."
  },
  {
    name: "Finance & Accounting",
    slug: "finance",
    description: "Financial operations and accounting: budget requests and approval processes, " \
                 "purchase order creation and vendor setup, invoice submission and payment timelines, " \
                 "financial reporting and month-end close, cost center codes and GL accounts, " \
                 "capital expenditure requests, contract and NDA processes, " \
                 "and accounting policy questions. " \
                 "For travel expenses specifically, see Travel & Expenses."
  },
  {
    name: "Office Services",
    slug: "office-services",
    description: "Administrative support and office operations: office supply requests and ordering, " \
                 "mail and package delivery procedures, conference room booking and AV equipment, " \
                 "catering and event support, visitor registration and guest WiFi, " \
                 "printing and copying services, office moves and desk setup, " \
                 "and general administrative assistance. " \
                 "For building maintenance issues, see Building & Facilities."
  }
]

spaces = spaces_data.map do |attrs|
  Space.find_or_create_by!(slug: attrs[:slug]) do |s|
    s.name = attrs[:name]
    s.description = attrs[:description]
  end
end

puts "  Created #{spaces.count} spaces"

# Assign space moderators
puts "Assigning space moderators..."

# Look up users and spaces by their attributes
moderators = User.where(email: [
  "sarah.chen@example.com",
  "marcus.johnson@example.com",
  "elena.rodriguez@example.com"
]).order(:email).to_a

experts = User.where(email: "senior.dev.mike@example.com").to_a

rails_space = Space.find_by!(slug: "ruby-on-rails")
js_space = Space.find_by!(slug: "javascript")
python_space = Space.find_by!(slug: "python")
devops_space = Space.find_by!(slug: "devops")

# elena, marcus, sarah (alphabetically by email)
rails_space.add_moderator(moderators[2]) # sarah
rails_space.add_moderator(experts[0]) if experts[0] # mike
js_space.add_moderator(moderators[1]) # marcus
python_space.add_moderator(moderators[0]) # elena
devops_space.add_moderator(moderators[2]) # sarah

# Assign moderators to business spaces
hr_space = Space.find_by!(slug: "human-resources")
facilities_space = Space.find_by!(slug: "facilities")
parking_space = Space.find_by!(slug: "parking")
travel_space = Space.find_by!(slug: "travel")
product_space = Space.find_by!(slug: "product-management")
project_space = Space.find_by!(slug: "project-management")
finance_space = Space.find_by!(slug: "finance")
office_space = Space.find_by!(slug: "office-services")

# Look up business staff
hr_director = User.find_by(email: "patricia.wells@example.com")
facilities_director = User.find_by(email: "robert.jenkins@example.com")
travel_manager = User.find_by(email: "barbara.stone@example.com")
vp_product = User.find_by(email: "amanda.foster@example.com")
pmo_director = User.find_by(email: "stephanie.clark@example.com")
cfo = User.find_by(email: "elizabeth.moore@example.com")
office_manager = User.find_by(email: "gloria.martinez@example.com")

hr_space.add_moderator(hr_director) if hr_director
facilities_space.add_moderator(facilities_director) if facilities_director
parking_space.add_moderator(facilities_director) if facilities_director # Parking falls under facilities
travel_space.add_moderator(travel_manager) if travel_manager
product_space.add_moderator(vp_product) if vp_product
project_space.add_moderator(pmo_director) if pmo_director
finance_space.add_moderator(cfo) if cfo
office_space.add_moderator(office_manager) if office_manager

puts "  Assigned moderators to spaces"

# Assign space publishers (users who can write articles)
puts "Assigning space publishers..."

# Technical spaces - experts can publish articles
rails_space.add_publisher(experts[0]) if experts[0] # mike_seniordev
rails_space.add_publisher(moderators[2]) if moderators[2] # sarah

js_space.add_publisher(moderators[1]) if moderators[1] # marcus
js_space.add_publisher(User.find_by(email: "architect.lisa@example.com"))

python_space.add_publisher(moderators[0]) if moderators[0] # elena
python_space.add_publisher(User.find_by(email: "prof.aisha.patel@example.com"))

devops_space.add_publisher(moderators[2]) if moderators[2] # sarah
devops_space.add_publisher(User.find_by(email: "tech.lead.omar@example.com"))

# Business spaces - department heads can publish
hr_space.add_publisher(hr_director) if hr_director
hr_space.add_publisher(User.find_by(email: "daniel.oconnor@example.com")) # Benefits manager

facilities_space.add_publisher(facilities_director) if facilities_director
facilities_space.add_publisher(office_manager) if office_manager

finance_space.add_publisher(cfo) if cfo
finance_space.add_publisher(User.find_by(email: "richard.chang@example.com")) # Controller

travel_space.add_publisher(travel_manager) if travel_manager

product_space.add_publisher(vp_product) if vp_product
product_space.add_publisher(User.find_by(email: "derek.washington@example.com")) # Sr PM

project_space.add_publisher(pmo_director) if pmo_director
project_space.add_publisher(User.find_by(email: "brandon.lee@example.com")) # Sr Project Manager

# Admin can publish everywhere
admin_user = User.find_by(email: "admin@example.com")
spaces.each do |space|
  space.add_publisher(admin_user) if admin_user
end

puts "  Assigned publishers to spaces"
