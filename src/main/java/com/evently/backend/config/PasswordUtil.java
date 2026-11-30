package com.evently.backend.config;

import java.security.SecureRandom;
import java.security.MessageDigest;
import javax.crypto.SecretKeyFactory;
import javax.crypto.spec.PBEKeySpec;
import java.util.Base64;

public class PasswordUtil {
    public static String hash(String password) {
        PBEKeySpec spec = null;
        try {
            byte[] salt = new byte[16];
            new SecureRandom().nextBytes(salt);
            spec = new PBEKeySpec(password.toCharArray(), salt, 120000, 256);
            byte[] result = SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256")
                    .generateSecret(spec).getEncoded();
            return Base64.getEncoder().encodeToString(salt) + ":"
                    + Base64.getEncoder().encodeToString(result);
        } catch (Exception exception) {
            throw new IllegalStateException("Could not hash the password.", exception);
        } finally {
            if (spec != null) {
                spec.clearPassword();
            }
        }
    }

    public static boolean verify(String password, String stored) {
        if (password == null || stored == null) {
            return false;
        }
        PBEKeySpec spec = null;
        try {
            String[] parts = stored.split(":", -1);
            if (parts.length != 2) {
                return false;
            }
            byte[] salt = Base64.getDecoder().decode(parts[0]);
            byte[] expected = Base64.getDecoder().decode(parts[1]);
            spec = new PBEKeySpec(password.toCharArray(), salt, 120000, 256);
            byte[] actual = SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256")
                    .generateSecret(spec).getEncoded();
            return MessageDigest.isEqual(expected, actual);
        } catch (Exception exception) {
            return false;
        } finally {
            if (spec != null) {
                spec.clearPassword();
            }
        }
    }
}
