/* Files that hold keys or passwords by their kind. A sample of an .env holds
   none, and `.pub` is the public half. */
const kept =
  /(?:^|\/)(?:\.env(?!\.(?:example|sample|template|dist)$)(?:[.\-_][^/]*)?|\.envrc|\.netrc|\.npmrc|\.pypirc|\.pgpass|\.htpasswd|key\.properties|id_(?:rsa|dsa|ecdsa|ed25519)[^/.]*)$|(?:^|\/)\.(?:ssh|aws|gnupg|kube|docker)(?:\/|$)|[^/]\.(?:pem|key|p8|p12|pfx|jks|keystore)$/iu;

/** Whether a file is of a kind that holds secrets, by its name. */
export const mayHoldSecret = (path: string): boolean => kept.test(path);

const between = /[\s"'`;|&()<>{}[\],=:@$]+/u;

/** Whether a command names such a file. It is read without its quotes and
    backslashes too, as the shell joins what they part. */
export const namesSecret = (command: string): boolean =>
  [command, command.replaceAll(/["'\\]/gu, "")].some((text) => text.split(between).some((word) => kept.test(word)));
