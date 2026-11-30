<script setup lang="ts">
import { computed } from 'vue'
import { mdiLogout } from '@mdi/js'
import { useAuthStore } from '../../stores/auth'

const auth = useAuthStore()
const initial = computed(() => auth.user?.email.charAt(0).toUpperCase() ?? '')
</script>

<template>
  <v-app-bar flat border="b">
    <v-app-bar-title>rails-api-vite-vue-template</v-app-bar-title>

    <v-menu v-if="auth.user" min-width="240">
      <template #activator="{ props }">
        <v-btn v-bind="props" icon aria-label="Account menu">
          <v-avatar color="primary" size="36">{{ initial }}</v-avatar>
        </v-btn>
      </template>

      <v-card>
        <v-list>
          <v-list-item :title="auth.user.email" subtitle="Signed in with Google" />
          <v-divider />
          <v-list-item :prepend-icon="mdiLogout" title="Sign out" @click="auth.signOut()" />
        </v-list>
      </v-card>
    </v-menu>
  </v-app-bar>
</template>
