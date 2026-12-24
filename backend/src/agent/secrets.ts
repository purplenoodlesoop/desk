/* Files that hold keys or passwords by their kind. A sample of an .env holds
   none, and `.pub` is the public half. */
const kept =
  /(?:^|\/)(?:\.env(?!\.(?:example|sample|template|dist)$)(?:[.\-_][^/]*)?|\.envrc|\.netrc|\.npmrc|\.pypirc|\.pgpass|\.htpasswd|key\.properties|id_(?:rsa|dsa|ecdsa|ed25519)[^/.]*)$|(?:^|\/)\.(?:ssh|aws|gnupg|kube|docker)(?:\/|$)|[^/]\.(?:pem|key|p8|p12|pfx|jks|keystore)$/iu;

const named = /secret|credential/iu;

/* Common in ordinary code too, such as password_field.dart. */
const oftenCode = /passw|token/iu;

const code = /\.(?:[cm]?[jt]sx?|dart|swift|kts?|java|py|rb|go|rs|hs|c|cc|cpp|h|m|mm|cs|php|vue|css|scss|html|arb|md)$/iu;

/** Whether a file's name says that it may hold a secret. */
export const mayHoldSecret = (path: string): boolean => kept.test(path) || named.test(path) || (oftenCode.test(path) && !code.test(path));

const between = /[\s"'`;|&()<>{}[\],=:@$]+/u;

/**
 * The first word of a command that names such a file. `token` or `password`
 * alone is only a word; with a slash or a dot it is a file. The command is read
 * without its quotes and backslashes too, as the shell joins what they part.
 */
export const secretIn = (command: string): string | undefined =>
  [command, command.replaceAll(/["'\\]/gu, "")]
    .flatMap((text) => text.split(between))
    .find((word) => kept.test(word) || named.test(word) || (/[./]/u.test(word) && mayHoldSecret(word)));
