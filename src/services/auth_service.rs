use crate::domain::auth::{AuthFailure, AuthSession, LockoutPolicy, LoginCredentials};
use crate::services::auth_repository::AuthRepository;

/// Coordinates credential validation, lockout enforcement, and login verification.
pub struct AuthService<R: AuthRepository> {
    repository: R,
    lockout_policy: LockoutPolicy,
}

impl<R: AuthRepository> AuthService<R> {
    pub fn new(repository: R) -> Self {
        Self {
            repository,
            lockout_policy: LockoutPolicy::default(),
        }
    }

    pub fn validate_before_submit(
        &self,
        username: &str,
        password: &str,
        remember_session: bool,
    ) -> Result<LoginCredentials, AuthFailure> {
        if self.lockout_policy.is_locked() {
            return Err(AuthFailure::AccountLocked);
        }
        LoginCredentials::validate(username, password, remember_session)
            .map_err(AuthFailure::Validation)
    }

    pub fn authenticate(&mut self, credentials: &LoginCredentials) -> Result<AuthSession, AuthFailure> {
        if self.lockout_policy.is_locked() {
            return Err(AuthFailure::AccountLocked);
        }

        match self.repository.verify(credentials) {
            Some(session) => {
                self.lockout_policy.reset();
                Ok(session)
            }
            None => Err(self.lockout_policy.record_failure()),
        }
    }

    pub fn reset_session_state(&mut self) {
        self.lockout_policy.reset();
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::domain::auth::RouteTarget;
    use crate::services::auth_repository::MockAuthRepository;

    #[test]
    fn authenticates_valid_operator() {
        let mut service = AuthService::new(MockAuthRepository::instant());
        let creds = service
            .validate_before_submit("operator.sari@vms.internal", "rahasia123", true)
            .unwrap();
        let session = service.authenticate(&creds).unwrap();
        assert_eq!(session.target_route, RouteTarget::LiveView);
        assert!(session.remember_session);
    }

    #[test]
    fn fails_on_invalid_password_and_tracks_attempts() {
        let mut service = AuthService::new(MockAuthRepository::instant());
        let creds = service
            .validate_before_submit("admin@vms.internal", "salah", false)
            .unwrap();
        let err = service.authenticate(&creds).unwrap_err();
        assert_eq!(
            err,
            AuthFailure::InvalidCredentials {
                remaining_attempts: 4
            }
        );
    }
}
