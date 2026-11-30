import { defineStore } from 'pinia'
import { ref } from 'vue'
import type { User } from '../types'
import * as authService from '../services/auth'

export const useAuthStore = defineStore('auth', () => {
  const user = ref<User | null>(null)

  async function signIn(email: string, password: string) {
    user.value = await authService.signIn(email, password)
  }

  async function signOut() {
    await authService.signOut()
    user.value = null
  }

  return { user, signIn, signOut }
})
