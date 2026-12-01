<script setup lang="ts">
import { onMounted, ref } from 'vue'
import { useRouter } from 'vue-router'
import { setToken } from '../../services/api'
import { googleSignInUrl } from '../../services/auth'
import { useAuthStore } from '../../stores/auth'

const router = useRouter()
const auth = useAuthStore()
const failed = ref(false)

onMounted(async () => {
  const params = new URLSearchParams(window.location.hash.slice(1))
  const token = params.get('token')

  if (!token) {
    failed.value = true
    return
  }

  setToken(`Bearer ${token}`)
  try {
    await auth.fetchUser()
    await router.replace({ name: 'home' })
  } catch {
    failed.value = true
  }
})
</script>

<template>
  <v-container class="fill-height" max-width="480">
    <v-alert v-if="failed" type="error" variant="tonal" class="w-100">
      Google sign-in failed.
      <template #append>
        <v-btn :to="{ name: 'home' }" variant="text">Back</v-btn>
      </template>
    </v-alert>

    <div v-else class="w-100 text-center">
      <v-progress-circular indeterminate color="primary" />
      <p class="mt-4 text-medium-emphasis">Signing you in…</p>
    </div>
  </v-container>
</template>
