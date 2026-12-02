import type { User } from '../types'
import { request, setToken } from './api'

export const signIn = (email: string, password: string) =>
  request<User>('/auth/sign_in', { method: 'POST', body: JSON.stringify({ user: { email, password } }) })

export const signOut = async () => {
  try {
    await request<void>('/auth/sign_out', { method: 'DELETE' })
  } finally {
    setToken(null)
  }
}

export const me = () => request<User>('/me')

export const googleSignInUrl = '/api/v1/auth/google_oauth2'
