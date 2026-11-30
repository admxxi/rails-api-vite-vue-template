import type { ApiError } from '../types'

const TOKEN_KEY = 'token'

export const getToken = () => localStorage.getItem(TOKEN_KEY)
export const setToken = (token: string | null) =>
  token ? localStorage.setItem(TOKEN_KEY, token) : localStorage.removeItem(TOKEN_KEY)

export class ApiRequestError extends Error {
  status: number
  body: ApiError

  constructor(status: number, body: ApiError) {
    super(body.error)
    this.status = status
    this.body = body
  }
}

export async function request<T>(path: string, init: RequestInit = {}): Promise<T> {
  const headers = new Headers(init.headers)
  const token = getToken()
  if (token) headers.set('Authorization', token)
  if (init.body && !(init.body instanceof FormData)) headers.set('Content-Type', 'application/json')

  const response = await fetch(`/api/v1${path}`, { ...init, headers })

  const authorization = response.headers.get('Authorization')
  if (authorization) setToken(authorization)

  if (response.status === 401) setToken(null)
  if (!response.ok) {
    throw new ApiRequestError(response.status, await response.json().catch(() => ({ error: response.statusText })))
  }
  return response.status === 204 ? (undefined as T) : response.json()
}
