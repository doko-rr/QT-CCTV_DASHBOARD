use std::time::Duration;

use crate::domain::auth::{resolve_role_and_route, AuthSession, LoginCredentials};

/// Port for credential verification against an authentication backend.
pub trait AuthRepository: Send + Sync {
    fn verify(&self, credentials: &LoginCredentials) -> Option<AuthSession>;
}

/// In-memory mock repository for local development and UI verification.
#[derive(Debug, Clone)]
pub struct MockAuthRepository {
    simulated_latency: Duration,
}

impl Default for MockAuthRepository {
    fn default() -> Self {
        Self {
            simulated_latency: Duration::from_millis(700),
        }
    }
}

impl MockAuthRepository {
    #[cfg(test)]
    pub fn instant() -> Self {
        Self {
            simulated_latency: Duration::ZERO,
        }
    }
}

impl AuthRepository for MockAuthRepository {
    fn verify(&self, credentials: &LoginCredentials) -> Option<AuthSession> {
        if !self.simulated_latency.is_zero() {
            std::thread::sleep(self.simulated_latency);
        }

        // Reject "salah" to exercise invalid-credential and lockout flows.
        if credentials.password().eq_ignore_ascii_case("salah") {
            return None;
        }

        let (role, target_route) = resolve_role_and_route(credentials.username());
        Some(AuthSession {
            username: credentials.username().to_string(),
            role,
            target_route,
            remember_session: credentials.remember_session(),
        })
    }
}
