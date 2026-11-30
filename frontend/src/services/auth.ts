import type { User } from '../types'
import { request, setToken } from './api'

export const signIn = (email: string, password: string) =>
  request<User>('/auth/sign_in', { method: 'POST', body: JSON.stringify({ user: { email, password } }) })

export const signOut = async () => {
  await request<void>('/auth/sign_out', { method: 'DELETE' })
  setToken(null)
}

export const me = () => request<User>('/me')
