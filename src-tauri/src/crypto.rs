use aws_lc_rs::aead::{Aad, LessSafeKey, Nonce, UnboundKey, AES_256_GCM};
use aws_lc_rs::agreement::{self, PrivateKey as AgreementPrivateKey};
use aws_lc_rs::hkdf::{self, Salt};

use aws_lc_rs::signature::{self, Ed25519KeyPair, KeyPair as SignatureKeyPair, PqdsaKeyPair};
use bip39::Mnemonic;
use serde::Serialize;

const OWNER_ENCRYPTION_PUBLIC_KEY: &str = "GW1.t4WLpPBzKEExP0d2qonenuc5B9F5StdwjgtvYkfy+3A=.pHJw6zSQl6OqYWAp2XI+BfUQJVAFrYRL26c7+8NAbFzGfaiISwWXY3CjXtpYTxsxXunCgOWhrTjLjbef8qMFJ0TD0Zikr4hcYOlehNSahkWFRLA0TsBBr2R9J0ys4NGt0KZqs3gm4xXJ7+J5cowCsROIeRIEc1BVdTRzbEOLIoacZKKO9WHI4Kg66muC2HIwjFy0s/A3LejOQ1GmGpZ7s4ympGdk8Wdl/emD96HHnJO/0dRV1eFmj2LHQZFGBoaR6Gaef1yviNgX4xAW3ko8kgJQMVqlpFQtWIx3eUa0BaV+drfB4/GPmTSjpDhMF3OcdNdwjuOexxCLbXaH78J1z6GOzbBS0KwwQhpIvjlW9VRNUEI93ForBtFHKeIlOTkY22FFCYgrOTUnpbKOLKhYSep1+ZMPzyN6b2liUGNoCGe77QUyOaOMfvdF/LVenhcHJlArNBaHE/sYlndvldy0WquCpeES5XXFJsnI6JoCE6pAK4GY4txDuJCrAsc/rkg6J0sw/qZIx3GQsOJH/+ldbtBDsfREv+qXgupR9bQoAsAnnxwSoSNKQKMkdQxS37EgLiJDG4oNLyGcn+orP9yLH6FZkJwSSzUMoPReVMdcmxWQlLQZ0CwbaNCrSmg5Z3PJz+IUyUNf0GhWzVuCWUxLn2tnf+pwT1N6CfYonexiMCajGGuuFEkS8hqxAUp/dXMCZChVwmGKh/URlvZGk6RgSpUQqrwfMibD5gN9gyEw/3duH2sjAuNGERqEB0kiBfi12IpvHEar+YaG9AgeE9ZrjjR68HW4MMh1JYo/7faWO8KBCUZGKgtYuWPClPyNglOu5RpQIctr5LWMQikCHlx0XRS4SyF25TUXb5B5qAQ6DTVRyZE2Eoou9KdIwTK5o4QEUcB5LTCe1yJXFxCD+/coCLY44Sw4oOFoTtIkptjOMEOtwoVTwxxBX5OS3dmHU1putdVpoEaPttRK6FAHaiJic2aVBnKmHeG2UHN/r6YvCPEPAzgFhaGSlRM9AMYCAJw4mCuTCeqsP4iKfPut/8F4uqVoVWplQeSCbMh7Ywxtq1yxESI/L6ObbLcGL4ZnP/oKQPhMl5hZH1Rzcup016lJUUcYpXokbkW7TCnNbRuxa1R+Ste93BApWmRlwiyX5CtDo+suiAiaZ/QIWHDJV4wwf2II9wppAtiIGyuICmey6qFLcDFoJvBmioZCDtx/ybuBbqNW6kM1DvG1BiOMjraZOuSup9ZzKNa9RtKKaYSuf0xPRjZr6tSK2lYrJUAaVvxdwZFmSikCshc6LBEpAbhksdS+uAYCpsyLZ/teNyFN76hg4NqdmnjDy9ieigAu5IV1cAIaZgZQAnCSuMOT15Orv/eM6Usj4fILEaorqKEwoJSAu3p/y8eB2oSdP6PJNhFVZYUU15AKjuBs3Ms7izwH9fiWyRVQ6Qo3UNxU0KwjlkBjzTwN2kwb3QBEbSR9Z/UJfMLFGnVra1JXx+xebQurzLuVDJMYXtu/TwVRgMJ5bPQySztew3BKwXYLNDYtMnVU209iojxcaXe7OEJcYxKei4klgIbnORztWaUxnwwicZA=";

const OWNER_SIGNING_PUBLIC_KEY: &str = "GWS1.BnXyPFRXgnmdlP92Bgo39V+Ja4bI1YF/ogPzA8gMdEE=.WyiejgLN3aQQoGX9sHTVxFCShmm4KuRUVN7TXBHfzerNWCPjxiuI5xCJcnF6dkmNgN0K+zgMUvjEjSGRX4xd93OBVxmSZWu298Jn2MKzQQ4NRDqjEPjrwdCAm9/qFJytwlQHmWYIYRnaUi4pp7NIm78rgDDsZsX9Nqxp1vR6cnnwJBDTcKdqdId4AuT6C3xstPTJDSG1HaDpl1Xv0PeCZqwNkNk0gZdgl40Y/5AT8knGEeZiDyykuZ+sSgA4Os06Q+Q8FPuzqh47Bsu7/w3Yx+Ta+zIXnqLL0HVLnFwupIQXYGH2DyHX+ozxr8JFxBBwq4XzBWTL0ndaN/ZaOq4lMomx0+VNc17LY54iob1PS40gmOOaUtyoR0UW8W7PaToO2oMEUEk9cF/SGgQKLaYJg93Md4ppfXgWrGviQQWq1x0I7xvkvV5hLFoQquD+FAX/XdKVAf3JZMSpXu7nSsM2Au4M2x/ygsEhnFZ3Gfq4kn4pxO2dv0bSBMzp5uZEkQgqtDj10XKbOYUCZTJqsFVr+8H8RXHyzgizt/HhKEikvpY58/vPudlacqBhX6fXBXmggkvq967QXfO5ucTqS5lDnMWjN920/TzOdJQmJFsz9cEcleg84EMYv/U86IwRkXaSFkIGO/V3gQesmhp/DsvNFolXxlN4nz3926i2PryEciX18nAiHgkLwVWuwvH5kRGOSu1irFGjRyFy0GEiAIebSQ3LnsVlgbrDlgUC4lJNyOMxN6uHzeGwuFUNOI4edSu6ovFjqFJgqOn2rTvj6eaYrfqkKwAUTd13iSnfbqbBnmVcD/5xXwDO4VAbFibiwK/4NwskD97tu2yqfdaNP3GvFbjkqtDizMxxeX3W+Q1RI7/C+ZBsVqWWiMZgbTHZJ38WoXYLARxB9Q0msuMcVJineNHfSfF1liQxdrSNFf5Itvf9ACQyBgBZfDgz/J8tMsnmFGl3ACzwoJQJgeaOQ2nrFPrVSP6MYFmIsXpCaSnf9zSw+LkPuCL40ria3auMIIowqunpeksDPbQdppn/f+fY6vq9t0R1MxxERAPvDhhZpVOKn5CE40JRXmXiT+bUebZTXZ07mVGbO2ae+2ME2lOoVjEhIRsme3CnRwP6o1o5jes8il0v/LEUAC1Xzm0QRBTkHRpJuBfPJ9wByunAHBwYL4IJr0tXiaOs0BpT2nvWjs8HWGK5j+5r1Nmwlu3UVFXBPAScgBZJ8EjdnNYeegFl5DLUA6gMMk5rBu0954WXtVDMQj7qNmKSGvpPA8crjKf1etnRsbcG2C1UNUF523YWpb3jbDTSdLkSL0mSRhpcs1kxD50p7CrZLwbj3vSHtO5MyhP7UiEU1onwqaNL8KGDCe0WnbzV89B1wgj5TSCzy4Y7oH14WAszYVlcqHW6lRgGnJ2uoOcsk0EDIfdhXGYRGEeNxe+Du3C1Q5pnOczGYQifTXNYSJ4C+gcUYU1ur6bvwfNUrmPfxh0MzyZWDypEV0H8r0yVBI/A+TMj8ejwc96CYdm7ajdqfcSyRZjUEKMsiZkQuc65IX+uYX3vZXvJ7GlTYw78q0igsIuUBxo5FpibZQj2JxWK6XnO94V88CNt2BR83DAherST0LOyZg1G2HiSz9SebWFZIkaRp01smg7pa1Xc1FKQL5sOCa0VYvZlu8pQvEEHncvCSapEOB6yiTqtq45apGEs67efxxBhHuID34oBbouUNb/kbOBYAyxP0pb7GYeONZbGt/LnUf3B+yG8W0zjTlfdbv2D4ZJl6CM+gkIcYTGiVBUQcIwvQ2drkUPYVjHMm/D6WhTLnAXE73hDHPSFuAbvgdkPj8YUVx1gqsAY59sPCj069cZDPLEWgfEPaMHqW7d/4SaV+0BJ7ECFR8/HMCREA9bj9lW0u9WWACM9hYqFIJlHU2kkgcHC6obkxmBp5omvSGSweFm3bbnisl19O4";

#[derive(Serialize)]
pub struct RegistrationBundle {
    pub private_key: String,
    pub mnemonic: String,
    pub x25519_public: String,
    pub ed25519_public: String,
    pub mldsa65_public: String,
    pub mlkem768_public: String,
}

fn hex_encode(bytes: &[u8]) -> String {
    const HEX: &[u8] = b"0123456789abcdef";
    let mut out = String::with_capacity(bytes.len() * 2);
    for byte in bytes {
        out.push(HEX[(byte >> 4) as usize] as char);
        out.push(HEX[(byte & 0x0f) as usize] as char);
    }
    out
}

fn hkdf_derive(entropy: &[u8; 32], info: &[u8]) -> [u8; 32] {
    let salt = Salt::new(hkdf::HKDF_SHA512, b"gatewan-v1");
    let prk = salt.extract(entropy);
    let info_slice = [info];
    let okm = prk.expand(&info_slice, &AES_256_GCM).expect("hkdf expand");
    let mut out = [0u8; 32];
    okm.fill(&mut out).expect("hkdf fill");
    out
}

#[tauri::command]
pub fn generate_registration_bundle() -> Result<RegistrationBundle, String> {
    // 32 bytes of entropy = the user's private key.
    let mut entropy = [0u8; 32];
    aws_lc_rs::rand::fill(&mut entropy).map_err(|_| "rng failure".to_string())?;

    // BIP-39 English, 24 words.
    let mnemonic = Mnemonic::from_entropy(&entropy).map_err(|e| format!("bip39: {e}"))?;
    let phrase = mnemonic.to_string();

    // Derive per-algorithm private keys from the entropy.
    let x_seed = hkdf_derive(&entropy, b"x25519");
    let e_seed = hkdf_derive(&entropy, b"ed25519");
    let m_seed = hkdf_derive(&entropy, b"mldsa65");

    // X25519
    let x_priv = AgreementPrivateKey::from_private_key(&agreement::X25519, &x_seed)
        .map_err(|e| format!("x25519: {e}"))?;
    let x_pub = x_priv
        .compute_public_key()
        .map_err(|e| format!("x25519 pub: {e}"))?;

    // Ed25519
    let e_kp = Ed25519KeyPair::from_seed_unchecked(&e_seed).map_err(|e| format!("ed25519: {e}"))?;

    // ML-DSA-65
    let m_kp = PqdsaKeyPair::from_seed(&signature::ML_DSA_65_SIGNING, &m_seed)
        .map_err(|e| format!("mldsa65: {e}"))?;

    // ML-KEM-768 (random, backed up separately)
    let kem_alg: &'static aws_lc_rs::kem::Algorithm = &aws_lc_rs::kem::ML_KEM_768;
    let kem_dec = aws_lc_rs::kem::DecapsulationKey::generate(kem_alg)
        .map_err(|e| format!("mlkem gen: {e}"))?;
    let kem_enc = kem_dec
        .encapsulation_key()
        .map_err(|e| format!("mlkem enc: {e}"))?;

    // Build a backup of the ML-KEM decapsulation key, encrypted with the
    // X25519-derived key using AES-256-GCM. The nonce is all zero here
    // because the key is single-use; production should use a random nonce.
    let kem_secret_bytes = kem_dec
        .key_bytes()
        .map_err(|e| format!("mlkem key_bytes: {e}"))?;
    let kem_secret_slice: &[u8] = kem_secret_bytes.as_ref();
    let unbound = UnboundKey::new(&AES_256_GCM, &x_seed).map_err(|e| format!("aead key: {e}"))?;
    let less_safe = LessSafeKey::new(unbound);
    let mut in_out = kem_secret_slice.to_vec();
    let nonce = Nonce::assume_unique_for_key([0u8; 12]);
    less_safe
        .seal_in_place_append_tag(nonce, Aad::empty(), &mut in_out)
        .map_err(|e| format!("aead seal: {e}"))?;
    // in_out now holds ciphertext+tag; unused beyond this point but kept to
    // exercise the path. (Backup transport is wired up in a later step.)
    let _ = in_out;

    Ok(RegistrationBundle {
        private_key: hex_encode(&entropy),
        mnemonic: phrase,
        x25519_public: hex_encode(x_pub.as_ref()),
        ed25519_public: hex_encode(e_kp.public_key().as_ref()),
        mldsa65_public: hex_encode(m_kp.public_key().as_ref()),
        mlkem768_public: hex_encode(
            kem_enc
                .key_bytes()
                .map_err(|e| format!("mlkem pub: {e}"))?
                .as_ref(),
        ),
    })
}

// Keep owner keys referenced so they are not stripped and to document intent.
#[allow(dead_code)]
pub fn owner_encryption_public_key() -> &'static str {
    OWNER_ENCRYPTION_PUBLIC_KEY
}

#[allow(dead_code)]
pub fn owner_signing_public_key() -> &'static str {
    OWNER_SIGNING_PUBLIC_KEY
}
