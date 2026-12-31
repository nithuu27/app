import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rainwater_calculator/core/auth_exception.dart';
import 'package:rainwater_calculator/services/auth_service.dart';
import 'package:rainwater_calculator/services/firebase_rest_auth_backend.dart';
import 'package:rainwater_calculator/services/local_secure_auth_backend.dart';
import 'package:rainwater_calculator/services/session_storage.dart';
import 'package:rainwater_calculator/utils/password_hasher.dart';
import 'package:rainwater_calculator/utils/validators.dart';

void main() {
  group('Validators', () {
    test('validates email addresses', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('invalid-email'), isNotNull);
      expect(Validators.email('Family@Example.COM'), isNull);
    });

    test('enforces strong password rules', () {
      expect(Validators.strongPassword('short'), isNotNull);
      expect(Validators.strongPassword('alllowercase1!'), isNotNull);
      expect(Validators.strongPassword('ALLUPPERCASE1!'), isNotNull);
      expect(Validators.strongPassword('NoNumbers!!'), isNotNull);
      expect(Validators.strongPassword('NoSpecial123'), isNotNull);
      expect(Validators.strongPassword('MealMatrx@2026'), isNull);
    });

    test('validates names, confirmation, and codes', () {
      expect(Validators.fullName('A'), isNotNull);
      expect(Validators.fullName('Priya Nair'), isNull);
      expect(Validators.confirmPassword('Abc@1234', 'Xyz@1234'), isNotNull);
      expect(Validators.confirmPassword('Abc@1234', 'Abc@1234'), isNull);
      expect(Validators.verificationCode('12345'), isNotNull);
      expect(Validators.verificationCode('123456'), isNull);
    });
  });

  group('PasswordHasher', () {
    test('produces unique salted hashes and verifies correctly', () {
      final saltA = PasswordHasher.generateSalt();
      final saltB = PasswordHasher.generateSalt();
      final hashA = PasswordHasher.hashPassword(
        password: 'MealMatrx@2026',
        salt: saltA,
        iterations: 100,
      );
      final hashB = PasswordHasher.hashPassword(
        password: 'MealMatrx@2026',
        salt: saltB,
        iterations: 100,
      );
      expect(hashA, isNot(equals(hashB)));
      expect(
        PasswordHasher.verifyPassword(
          password: 'MealMatrx@2026',
          salt: saltA,
          expectedHash: hashA,
          iterations: 100,
        ),
        isTrue,
      );
      expect(
        PasswordHasher.verifyPassword(
          password: 'WrongPassword@1',
          salt: saltA,
          expectedHash: hashA,
          iterations: 100,
        ),
        isFalse,
      );
    });
  });

  group('LocalSecureAuthBackend', () {
    late DateTime now;
    late LocalSecureAuthBackend backend;

    setUp(() {
      now = DateTime.utc(2026, 12, 31, 10, 0);
      backend = LocalSecureAuthBackend(
        hashIterations: 50,
        clock: () => now,
        useMemoryStore: true,
      );
    });

    test('registers, prevents duplicates (case-insensitive), verifies, and logs in', () async {
      final reg = await backend.register(
        displayName: 'Priya Nair',
        familyName: 'Nair Family',
        email: 'Priya@MealMatrx.com',
        password: 'StrongPassword@1',
      );

      expect(reg.session.user.email, 'priya@mealmatrx.com');
      expect(reg.session.user.emailVerified, isFalse);
      expect(reg.devVerificationCode, hasLength(6));

      await expectLater(
        () => backend.register(
          displayName: 'Duplicate User',
          email: '  priya@mealmatrx.com ',
          password: 'StrongPassword@1',
        ),
        throwsA(
          isA<AuthException>().having(
            (e) => e.code,
            'code',
            AuthErrorCode.emailAlreadyExists,
          ),
        ),
      );

      await expectLater(
        () => backend.verifyEmail(session: reg.session, code: '000000'),
        throwsA(
          isA<AuthException>().having(
            (e) => e.code,
            'code',
            AuthErrorCode.invalidCode,
          ),
        ),
      );

      final verified = await backend.verifyEmail(
        session: reg.session,
        code: reg.devVerificationCode,
      );
      expect(verified.user.emailVerified, isTrue);

      await backend.logout(verified);
      await expectLater(
        () => backend.refreshSession(verified),
        throwsA(
          isA<AuthException>().having(
            (e) => e.code,
            'code',
            AuthErrorCode.sessionExpired,
          ),
        ),
      );

      final loggedIn = await backend.login(
        email: 'priya@mealmatrx.com',
        password: 'StrongPassword@1',
      );
      expect(loggedIn.user.emailVerified, isTrue);

      await expectLater(
        () => backend.login(
          email: 'priya@mealmatrx.com',
          password: 'WrongPassword@1',
        ),
        throwsA(
          isA<AuthException>().having(
            (e) => e.code,
            'code',
            AuthErrorCode.invalidCredentials,
          ),
        ),
      );
    });

    test('rejects expired verification code and supports resend', () async {
      final reg = await backend.register(
        displayName: 'Arjun',
        email: 'arjun@mealmatrx.com',
        password: 'StrongPassword@1',
      );

      now = now.add(const Duration(minutes: 20));
      await expectLater(
        () => backend.verifyEmail(
          session: reg.session,
          code: reg.devVerificationCode,
        ),
        throwsA(
          isA<AuthException>().having(
            (e) => e.code,
            'code',
            AuthErrorCode.codeExpired,
          ),
        ),
      );

      final freshCode = await backend.sendEmailVerification(reg.session);
      expect(freshCode, hasLength(6));
      final verified = await backend.verifyEmail(
        session: reg.session,
        code: freshCode,
      );
      expect(verified.user.emailVerified, isTrue);
    });

    test('handles forgot/reset password and invalidates old credentials and session', () async {
      final reg = await backend.register(
        displayName: 'Meera',
        email: 'meera@mealmatrx.com',
        password: 'OldPassword@1',
      );

      final reset = await backend.requestPasswordReset(
        email: 'MEERA@mealmatrx.com',
      );
      expect(reset.devResetCode, hasLength(6));

      await expectLater(
        () => backend.confirmPasswordReset(
          email: 'meera@mealmatrx.com',
          code: '999999',
          newPassword: 'NewPassword@2',
        ),
        throwsA(
          isA<AuthException>().having(
            (e) => e.code,
            'code',
            AuthErrorCode.invalidCode,
          ),
        ),
      );

      await backend.confirmPasswordReset(
        email: 'meera@mealmatrx.com',
        code: reset.devResetCode!,
        newPassword: 'NewPassword@2',
      );

      // Existing session invalidated after password change.
      await expectLater(
        () => backend.refreshSession(reg.session),
        throwsA(
          isA<AuthException>().having(
            (e) => e.code,
            'code',
            AuthErrorCode.sessionExpired,
          ),
        ),
      );

      // Old password fails, new password succeeds.
      await expectLater(
        () => backend.login(
          email: 'meera@mealmatrx.com',
          password: 'OldPassword@1',
        ),
        throwsA(
          isA<AuthException>().having(
            (e) => e.code,
            'code',
            AuthErrorCode.invalidCredentials,
          ),
        ),
      );

      final loginNew = await backend.login(
        email: 'meera@mealmatrx.com',
        password: 'NewPassword@2',
      );
      expect(loginNew.user.email, 'meera@mealmatrx.com');
    });
  });

  group('FirebaseRestAuthBackend', () {
    test('registers via Identity Toolkit and maps EMAIL_EXISTS', () async {
      final seenActions = <String>[];
      var firstSignUp = true;

      final client = MockClient((request) async {
        seenActions.add(request.url.path);
        if (request.url.path.endsWith('accounts:signUp')) {
          if (firstSignUp) {
            firstSignUp = false;
            return http.Response(
              jsonEncode({
                'localId': 'fb_uid_1',
                'email': 'test@mealmatrx.com',
                'idToken': 'fb_id_token_1',
                'refreshToken': 'fb_refresh_1',
                'expiresIn': '3600',
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'error': {'message': 'EMAIL_EXISTS'}
            }),
            400,
          );
        }
        if (request.url.path.endsWith('accounts:update') ||
            request.url.path.endsWith('accounts:sendOobCode')) {
          return http.Response(jsonEncode({'ok': true}), 200);
        }
        if (request.url.path.endsWith('accounts:signInWithPassword')) {
          return http.Response(
            jsonEncode({
              'localId': 'fb_uid_1',
              'email': 'test@mealmatrx.com',
              'idToken': 'fb_id_token_2',
              'refreshToken': 'fb_refresh_2',
              'expiresIn': '3600',
            }),
            200,
          );
        }
        if (request.url.path.endsWith('accounts:lookup')) {
          return http.Response(
            jsonEncode({
              'users': [
                {
                  'localId': 'fb_uid_1',
                  'email': 'test@mealmatrx.com',
                  'displayName': 'Test User',
                  'emailVerified': true,
                  'createdAt': '1700000000000',
                }
              ]
            }),
            200,
          );
        }
        if (request.url.path.endsWith('/v1/token')) {
          return http.Response(
            jsonEncode({
              'id_token': 'fb_id_token_refreshed',
              'refresh_token': 'fb_refresh_refreshed',
              'expires_in': '3600',
            }),
            200,
          );
        }
        return http.Response(jsonEncode({}), 200);
      });

      final backend = FirebaseRestAuthBackend(
        apiKey: 'fake-test-key',
        client: client,
      );

      final reg = await backend.register(
        displayName: 'Test User',
        email: 'Test@MealMatrx.com',
        password: 'StrongPassword@1',
      );
      expect(reg.session.user.uid, 'fb_uid_1');
      expect(reg.session.user.emailVerified, isFalse);
      expect(seenActions, contains('/v1/accounts:signUp'));
      expect(seenActions, contains('/v1/accounts:sendOobCode'));

      await expectLater(
        () => backend.register(
          displayName: 'Test User',
          email: 'test@mealmatrx.com',
          password: 'StrongPassword@1',
        ),
        throwsA(
          isA<AuthException>().having(
            (e) => e.code,
            'code',
            AuthErrorCode.emailAlreadyExists,
          ),
        ),
      );

      final login = await backend.login(
        email: 'test@mealmatrx.com',
        password: 'StrongPassword@1',
      );
      expect(login.user.emailVerified, isTrue);

      final refreshed = await backend.refreshSession(login);
      expect(refreshed.idToken, 'fb_id_token_refreshed');
    });
  });

  group('AuthService bootstrap & rememberMe', () {
    test('clears session on bootstrap when rememberMe is false', () async {
      final storage = InMemorySessionStorage(onboardingCompleted: true);
      final backend = LocalSecureAuthBackend(
        hashIterations: 30,
        useMemoryStore: true,
      );
      final service = AuthService(backend: backend, storage: storage);

      final reg = await service.register(
        displayName: 'Kiran',
        email: 'kiran@mealmatrx.com',
        password: 'StrongPassword@1',
        rememberMe: false,
      );
      expect(reg.session.rememberMe, isFalse);

      final bootstrap = await service.bootstrap();
      expect(bootstrap.onboardingCompleted, isTrue);
      expect(bootstrap.session, isNull);
    });
  });
}
