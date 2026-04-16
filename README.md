```
  ----++                                ----++                    ---+++     
  ---+++                                ---++                     ---++      
 ----+---     -----     ---------  --------++ ------     -----   ----++----- 
 ---------+ --------++----------++--------+++--------+ --------++---++---++++
 ---+++---++ ++++---++---+++---++---+++---++---+++---++---++---++------++++  
----++ ---++--------++---++----++---++ ---++---++ ---+---++     -------++    
----+----+---+++---++---++----++---++----++---++---+++--++ --------+---++   
---------++--------+++--------+++--------++ -------+++ -------++---++----++  
 +++++++++   +++++++++- +++---++   ++++++++    ++++++    ++++++  ++++  ++++  
                     --------+++                                             
                       +++++++                                               
```

# bagdock-ruby

The official Ruby SDK for the Bagdock API — manage facilities, contacts, tenancies, invoices, marketplace listings, and loyalty programs with Faraday-powered HTTP.

[![Gem Version](https://img.shields.io/gem/v/bagdock.svg)](https://rubygems.org/gems/bagdock)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

## Install

```bash
gem install bagdock
```

Or add to your Gemfile:

```ruby
gem "bagdock"
```

## Quick start

```ruby
require "bagdock"

client = Bagdock.new(api_key: "sk_live_...")

# List operator facilities
facilities = client.operator.facilities.list

# Create a contact
contact = client.operator.contacts.create(
  email: "jane@example.com",
  first_name: "Jane",
  last_name: "Doe"
)

# Search marketplace
results = client.marketplace.search(city: "London", size: "medium")
```

## API reference

### `client.operator`

| Method | Description |
|--------|-------------|
| `facilities.list(**params)` | List facilities |
| `facilities.get(id)` | Get a facility |
| `contacts.list(**params)` | List contacts |
| `contacts.create(data)` | Create a contact |
| `listings.list(**params)` | List listings |
| `tenancies.list(**params)` | List tenancies |
| `units.list(**params)` | List units |
| `invoices.list(**params)` | List invoices |
| `payments.list(**params)` | List payments |

### `client.marketplace`

| Method | Description |
|--------|-------------|
| `search(**params)` | Search marketplace locations |
| `get_listing(id)` | Get a listing |
| `create_rental(data)` | Create a rental |
| `get_rental(id)` | Get a rental |

### `client.loyalty`

| Method | Description |
|--------|-------------|
| `create_member(data)` | Create a loyalty member |
| `get_member(id)` | Get a member |
| `award_points(data)` | Award points |
| `list_rewards(**params)` | List rewards |

## Error handling

```ruby
begin
  client.operator.contacts.get("con_nonexistent")
rescue Bagdock::ApiError => e
  puts "API error #{e.status}: #{e.code} — #{e.message}"
  puts "Request ID: #{e.request_id}"
end
```

## Configuration

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `api_key` | `String` | `BAGDOCK_API_KEY` env | **Required.** Your Bagdock API key |
| `base_url` | `String` | `https://api.bagdock.com/api/v1` | API base URL |
| `timeout` | `Integer` | `30` | Request timeout in seconds |
| `max_retries` | `Integer` | `2` | Max retry attempts for transient errors |

## License

MIT — see [LICENSE](LICENSE)
