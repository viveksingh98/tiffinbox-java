package c10u14;

/** c10-unit14's harness: Hash14 DIR NAME... - for each NAME, DIR/NAME (a run's password, 600) -> DIR/NAME.bcrypt (600): Spring Security's
 * delegating encoder's {bcrypt} form of it, the `bcrypt` store of the `compare` and `crossed` beats. Prints the SHAPE only. */
public final class Hash14 {
    public static void main(String[] a) throws Exception {
        var enc = org.springframework.security.crypto.factory.PasswordEncoderFactories.createDelegatingPasswordEncoder();
        java.nio.file.Path dir = java.nio.file.Path.of(a[0]);
        for (int i = 1; i < a.length; i++) {
            String pw = java.nio.file.Files.readString(dir.resolve(a[i])).strip();
            String h = enc.encode(pw);
            java.nio.file.Path out = dir.resolve(a[i] + ".bcrypt");
            java.nio.file.Files.writeString(out, h + "\n");
            java.nio.file.Files.setPosixFilePermissions(out, java.nio.file.attribute.PosixFilePermissions.fromString("rw-------"));
            System.out.println(a[i] + ": " + h.replaceAll("^(\\{bcrypt\\}\\$2[aby]\\$\\d\\d\\$).{53}$", "$1<53>"));
        }
    }
}
