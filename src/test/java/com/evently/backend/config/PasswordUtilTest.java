package com.evently.backend.config;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import org.junit.jupiter.api.Test;

class PasswordUtilTest {
    @Test
    void hashesUseUniqueSaltsAndVerifyOnlyTheOriginalPassword() {
        String firstHash = PasswordUtil.hash("correct horse battery staple");
        String secondHash = PasswordUtil.hash("correct horse battery staple");

        assertNotEquals(firstHash, secondHash);
        assertTrue(PasswordUtil.verify("correct horse battery staple", firstHash));
        assertFalse(PasswordUtil.verify("different password", firstHash));
    }

    @Test
    void malformedHashesAreRejected() {
        assertFalse(PasswordUtil.verify("password", "not-a-valid-hash"));
        assertFalse(PasswordUtil.verify(null, "salt:hash"));
    }
}
