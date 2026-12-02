<script setup lang="ts">
import { mdiGoogle } from '@mdi/js'
import { googleSignInUrl } from '../../services/auth'
import { useAuthStore } from '../../stores/auth'

const auth = useAuthStore()
</script>

<template>
  <v-container class="fill-height" max-width="480">
    <v-card v-if="auth.user" class="w-100 pa-4" rounded="lg" border flat>
      <v-card-title class="text-h5">Welcome back</v-card-title>
      <v-card-text>You are signed in as {{ auth.user.email }}.</v-card-text>
      <v-card-actions>
        <v-btn variant="tonal" @click="auth.signOut()">Sign out</v-btn>
      </v-card-actions>
    </v-card>

    <v-card v-else class="w-100 pa-4" rounded="lg" border flat>
      <v-card-title class="text-h5">Sign in</v-card-title>
      <v-card-text>Use your Google account to continue.</v-card-text>
      <v-card-actions>
        <v-btn
          :href="googleSignInUrl"
          :prepend-icon="mdiGoogle"
          color="primary"
          variant="flat"
          size="large"
          block
        >
          Sign in with Google
        </v-btn>
      </v-card-actions>
    </v-card>
  </v-container>
</template>
