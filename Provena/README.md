# Provena - Digital Art Registry Smart Contract

A Clarity smart contract for tracking digital artworks through their complete lifecycle, including provenance recording, exhibition history, and ownership transfers on the Stacks blockchain.

## Overview

Provena provides a decentralized registry for digital art, enabling artists, curators, and galleries to mint, track, and manage artworks with full provenance history. The contract maintains immutable records of all artwork events, from initial minting through exhibitions, sales, and transfers.

## Features

- **Artwork Minting**: Create new digital art entries with metadata including description, edition size, and appraisal value
- **State Management**: Track artworks through five distinct lifecycle states
- **Provenance Recording**: Maintain immutable history of all artwork events and transactions
- **Curatorship Transfer**: Transfer responsibility and ownership between parties
- **Dispute Resolution**: Mark artworks as disputed with detailed reasoning
- **Exhibition Tracking**: Record venue information and exhibition history

## Artwork States

The contract defines five possible states for each artwork:

| State | Code | Description |
|-------|------|-------------|
| `state-minted` | `u0` | Artwork has been initially created |
| `state-listed` | `u1` | Artwork is available for sale or exhibition |
| `state-on-exhibition` | `u2` | Artwork is currently being exhibited |
| `state-sold` | `u3` | Artwork has been sold |
| `state-disputed` | `u4` | Artwork ownership or authenticity is under dispute |

## Data Structures

### Artwork Record

Each artwork contains the following information:

```clarity
{
  curator: principal,              // Current curator/owner
  artist: principal,               // Original artist
  current-gallery: string-ascii,   // Current location
  exhibition-venue: string-ascii,  // Exhibition venue name
  state: uint,                     // Current state (0-4)
  minted-at: uint,                // Block height when minted
  modified-at: uint,              // Last modification block height
  description: string-ascii,       // Artwork description
  edition-size: uint,             // Number of editions
  appraisal-value: uint           // Appraised value
}
```

### Provenance Record

Each provenance entry tracks an event:

```clarity
{
  event: string-ascii,        // Event type (MINTED, LISTED, etc.)
  participant: principal,     // Who performed the action
  timestamp: uint,           // Block height of the event
  venue: string-ascii,       // Location of the event
  details: string-ascii      // Additional event details
}
```

## Public Functions

### `mint-artwork`

Creates a new artwork entry and initializes its provenance record.

**Parameters:**
- `description` (string-ascii 200): Artwork description
- `exhibition-venue` (string-ascii 100): Venue name
- `current-gallery` (string-ascii 100): Current gallery location
- `edition-size` (uint): Number of editions
- `appraisal-value` (uint): Appraised value

**Returns:** `(ok artwork-id)` on success

**Example:**
```clarity
(contract-call? .artvault mint-artwork 
  "Abstract Digital Composition #42"
  "MoMA Digital Gallery"
  "Blockchain Art House"
  u10
  u50000)
```

### `update-artwork-state`

Updates the state of an artwork and records the change in provenance.

**Parameters:**
- `artwork-id` (uint): ID of the artwork
- `new-state` (uint): New state code (0-4)
- `new-venue` (string-ascii 100): New venue/gallery
- `details` (string-ascii 200): Details about the state change

**Returns:** `(ok true)` on success

**Authorization:** Only the current curator can update the state

**Example:**
```clarity
(contract-call? .artvault update-artwork-state 
  u1 
  state-on-exhibition 
  "Paris Digital Art Fair"
  "Featured in main exhibition hall")
```

### `transfer-artwork`

Transfers curatorship of an artwork to a new principal.

**Parameters:**
- `artwork-id` (uint): ID of the artwork
- `new-curator` (principal): Address of the new curator

**Returns:** `(ok true)` on success

**Authorization:** Only the current curator can transfer

**Example:**
```clarity
(contract-call? .artvault transfer-artwork 
  u1 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### `mark-artwork-disputed`

Marks an artwork as disputed, typically for authenticity or ownership challenges.

**Parameters:**
- `artwork-id` (uint): ID of the artwork
- `dispute-details` (string-ascii 200): Reason for the dispute

**Returns:** `(ok true)` on success

**Authorization:** Only the current curator can mark as disputed

**Example:**
```clarity
(contract-call? .artvault mark-artwork-disputed 
  u1 
  "Authenticity verification required")
```

## Read-Only Functions

### `get-artwork`

Retrieves complete artwork information.

**Parameters:**
- `artwork-id` (uint): ID of the artwork

**Returns:** `(optional artwork-data)`

### `get-provenance`

Retrieves a specific provenance entry for an artwork.

**Parameters:**
- `artwork-id` (uint): ID of the artwork
- `entry` (uint): Provenance entry index

**Returns:** `(optional provenance-data)`

### `get-total-artworks`

Returns the total number of artworks minted.

**Returns:** `uint`

### `get-next-artwork-id`

Returns the ID that will be assigned to the next minted artwork.

**Returns:** `uint`

### `is-valid-state`

Checks if a state code is valid.

**Parameters:**
- `state` (uint): State code to validate

**Returns:** `bool`

## Error Codes

| Error | Code | Description |
|-------|------|-------------|
| `err-owner-only` | `u100` | Action requires contract owner |
| `err-not-found` | `u101` | Artwork or record not found |
| `err-unauthorized` | `u102` | Caller lacks permission |
| `err-invalid-state` | `u103` | Invalid state code provided |
| `err-already-exists` | `u104` | Record already exists |

## Usage Examples

### Complete Artwork Lifecycle

```clarity
;; 1. Mint a new artwork
(contract-call? .artvault mint-artwork 
  "Cyberpunk Dreamscape #1"
  "Digital Renaissance Gallery"
  "NFT Collective"
  u5
  u100000)
;; Returns: (ok u1)

;; 2. List the artwork
(contract-call? .artvault update-artwork-state 
  u1 
  u1 
  "NFT Collective"
  "Available for purchase")

;; 3. Move to exhibition
(contract-call? .artvault update-artwork-state 
  u1 
  u2 
  "Berlin Art Week"
  "Featured artist showcase")

;; 4. Mark as sold
(contract-call? .artvault update-artwork-state 
  u1 
  u3 
  "Private Collection"
  "Sold at auction")

;; 5. Transfer to new curator
(contract-call? .artvault transfer-artwork 
  u1 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Security Considerations

- **Authorization**: All state-modifying functions check that the caller is the current curator
- **Immutable Records**: Provenance entries cannot be modified once created
- **State Validation**: All state transitions are validated before execution
- **Input Validation**: Empty strings and zero values are rejected where inappropriate

## Known Limitations

1. **Provenance Entry Counting**: The `get-provenance-entry` function currently always returns `u1`, meaning provenance entries may overwrite each other. This should be implemented with proper counter logic per artwork.

2. **No Provenance Iteration**: There's no built-in way to retrieve all provenance entries for an artwork. Consider adding a counter per artwork.

3. **Fixed String Lengths**: String fields have maximum lengths that cannot be exceeded.

4. **No Multi-Artist Support**: Each artwork is associated with a single artist at minting.

## Future Enhancements

- Implement proper provenance entry counting per artwork
- Add batch operations for multiple artworks
- Support for co-ownership and fractional ownership
- Integration with payment systems for sales
- Enhanced metadata storage options
- Artist royalty tracking
- Exhibition calendar management