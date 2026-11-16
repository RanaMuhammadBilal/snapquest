import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:snap_quest/Provider/SignInProvider.dart';
import 'package:snap_quest/SupabaseService.dart';

// This will tell build_runner to generate a MockSupabaseService
@GenerateMocks([SupabaseService])
import 'sign_in_provider_test.mocks.dart';

void main() {
  group('SignInProvider Tests', () {
    late MockSupabaseService mockService;
    late SignInProvider provider;

    setUp(() {
      mockService = MockSupabaseService();
      // Inject the mock service into the provider
      provider = SignInProvider(service: mockService);
    });

    test('Initial state is correct', () {
      expect(provider.isLoading, false);
      expect(provider.error, null);
    });

    test('Successful sign in sets isLoading to false and error to null', () async {
      // Arrange: mock the service to return a dummy user
      final dummyUser = User(
        id: '123',
        appMetadata: {},
        userMetadata: {},
        aud: 'authenticated',
        createdAt: DateTime.now().toIso8601String(),
      );
      
      when(mockService.signInWithEmail('test@test.com', 'password123'))
          .thenAnswer((_) async => dummyUser);

      // Act
      await provider.signIn('test@test.com', 'password123');

      // Assert
      expect(provider.isLoading, false);
      expect(provider.error, null);
      verify(mockService.signInWithEmail('test@test.com', 'password123')).called(1);
    });

    test('Failed sign in sets error message', () async {
      // Arrange: mock the service to throw an exception
      when(mockService.signInWithEmail('wrong@test.com', 'wrongpass'))
          .thenThrow(Exception('Auth Exception'));

      // Act
      await provider.signIn('wrong@test.com', 'wrongpass');

      // Assert
      expect(provider.isLoading, false);
      expect(provider.error, 'Exception: Auth Exception');
    });
  });
}
