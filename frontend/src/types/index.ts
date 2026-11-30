export interface User {
  id: number
  email: string
  created_at: string
}

export interface ApiError {
  error: string
  details?: Record<string, string[]>
}
