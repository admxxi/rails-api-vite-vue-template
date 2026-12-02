import { defineStore } from 'pinia'
import { ref } from 'vue'
import type { User } from '../types'
import { getToken } from '../services/api'
import * as authService from '../services/auth'

export const useAuthStore = defineStore('auth', () => {
  const user = ref<User | null>(null)

  async function signIn(email: string, password: string) {
    user.value = await authService.signIn(email, password)
  }

  async function fetchUser() {
    user.value = await authService.me()
  }

  // Restores the session after a page load: the token survives in localStorage, the user does not.
  async function init() {
    if (!getToken()) return
    try {
      await fetchUser()
    } catch {
      // Invalid or expired token (api.ts already cleared it on 401): stay signed out.
    }
  }

  async function signOut() {
    try {
      await authService.signOut()
    } finally {
      user.value = null
    }
  }

  return { user, signIn, fetchUser, init, signOut }
})
