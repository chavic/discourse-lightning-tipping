import { tracked } from "@glimmer/tracking";
import Service, { service } from "@ember/service";
import { i18n } from "discourse-i18n";
import { decryptMnemonic, encryptMnemonic, generateMnemonic } from "../utils/breez-crypto";

const STORAGE_KEY = "breez_tip_wallet_v1";

/**
 * Service responsible for loading the Breez SDK, managing the encrypted
 * mnemonic for the user's wallet, and preparing/sending payments.
 */
export default class BreezTipWallet extends Service {
  @service siteSettings;
  @service currentUser;

  /**
   * Whether the Breez SDK client is connected and ready to send payments.
   *
   * @type {boolean}
   */
  @tracked isReady = false;

  /**
   * Whether a connect or SDK load operation is in progress.
   *
   * @type {boolean}
   */
  @tracked isLoading = false;

  /**
   * Most recent error encountered by the service.
   *
   * @type {Error|null}
   */
  @tracked lastError = null;

  /**
   * Summary of the last prepared payment, including destination and fees.
   *
   * @type {{ feesSat: number, destination: object }|null}
   */
  @tracked prepareSummary = null;
  @tracked unlockAttempts = 0;
  @tracked currentUserId = null;

  #sdkModule = null;
  #sdk = null;
  #sessionMnemonic = null;

  get hasStoredWallet() {
    return Boolean(this.#readStoredMnemonic()?.ciphertext);
  }

  /**
   * Ensures the SDK is loaded and connected with the provided or stored mnemonic.
   *
   * @param {object} [options]
   * @param {string} [options.mnemonic]
   * @param {string} [options.passphrase]
   * @param {boolean} [options.rememberSession]
   * @returns {Promise<object>}
   */
  async ensureReady({ mnemonic, passphrase, rememberSession } = {}) {
    this.lastError = null;

    if (this.isReady && this.#sdk) {
      return this.#sdk;
    }

    const unlockedMnemonic =
      mnemonic ||
      this.#sessionMnemonic ||
      (passphrase ? await this.#decryptStored(passphrase) : null);

    if (!unlockedMnemonic) {
      throw this.#buildError("wallet_locked", i18n("breez_tip.modal.no_wallet"));
    }

    const sdkModule = await this.#loadSdk();

    const config = sdkModule.defaultConfig(
      this.siteSettings.breez_tip_network,
      this.siteSettings.breez_tip_breez_api_key || null
    );
    config.workingDir = "breez-tip";

    this.isLoading = true;
    try {
      this.#sdk = await sdkModule.connect({
        config,
        mnemonic: unlockedMnemonic,
      });
      this.isReady = true;
      this.unlockAttempts = 0;
      this.currentUserId = this.currentUser?.id;
      if (rememberSession) {
        this.#sessionMnemonic = unlockedMnemonic;
      }
      return this.#sdk;
    } catch (error) {
      const message =
        error?.message?.includes("Content Security Policy") ||
        error?.message?.includes("WASM")
          ? i18n("breez_tip.errors.csp_blocked")
          : error.message || i18n("breez_tip.modal.connect_error");

      throw this.#buildError("connect_failed", message, error);
    } finally {
      this.isLoading = false;
    }
  }

  async unlockStoredWallet(passphrase, rememberSession) {
    await this.#incrementUnlockAttempts();
    const mnemonic = await this.#decryptStored(passphrase);
    return this.ensureReady({ mnemonic, rememberSession });
  }

  /**
   * Imports a mnemonic, encrypts it locally, and connects the SDK.
   *
   * @param {object} options
   * @param {string} options.mnemonic
   * @param {string} options.passphrase
   * @param {boolean} [options.rememberSession]
   * @returns {Promise<object>}
   */
  async importWallet({ mnemonic, passphrase, rememberSession }) {
    this.unlockAttempts = 0;
    await this.#persistMnemonic(mnemonic, passphrase);
    return this.ensureReady({ mnemonic, rememberSession });
  }

  /**
   * Generates a mnemonic, stores it encrypted, and connects the SDK.
   *
   * @param {object} options
   * @param {string} options.passphrase
   * @param {boolean} [options.rememberSession]
   * @returns {Promise<string>}
   */
  async createWallet({ passphrase, rememberSession }) {
    this.unlockAttempts = 0;
    const mnemonic = await generateMnemonic();
    await this.#persistMnemonic(mnemonic, passphrase);
    await this.ensureReady({ mnemonic, rememberSession });
    return mnemonic;
  }

  /**
   * Prepares a send payment request using the connected SDK.
   *
   * @param {object} options
   * @param {string} options.destination
   * @param {number} options.amountSat
   * @returns {Promise<object>}
   */
  async preparePayment({ destination, amountSat }) {
    if (!this.#sdk) {
      throw this.#buildError("wallet_locked", i18n("breez_tip.modal.no_wallet"));
    }

    this.prepareSummary = null;

    try {
      const prepareResponse = await this.#sdk.prepareSendPayment({
        destination,
        amount: { type: "bitcoin", receiverAmountSat: amountSat },
      });

      this.prepareSummary = {
        feesSat: prepareResponse.feesSat || 0,
        destination: prepareResponse.destination,
      };

      return prepareResponse;
    } catch (error) {
      throw this.#buildError(
        "prepare_failed",
        error.message || i18n("breez_tip.modal.connect_error"),
        error
      );
    }
  }

  /**
   * Sends a payment using an earlier prepare response.
   *
   * @param {object} prepareResponse
   * @returns {Promise<object>}
   */
  async sendPayment(prepareResponse) {
    if (!this.#sdk) {
      throw this.#buildError("wallet_locked", i18n("breez_tip.modal.no_wallet"));
    }

    try {
      return await this.#sdk.sendPayment({ prepareResponse });
    } catch (error) {
      throw this.#buildError(
        "send_failed",
        error.message || i18n("breez_tip.modal.connect_error"),
        error
      );
    }
  }

  async #loadSdk() {
    if (this.#sdkModule) {
      return this.#sdkModule;
    }

    try {
      // WebAssembly must be initialized before using the SDK.
      this.#sdkModule = await import("@breeztech/breez-sdk-liquid/web");
      await this.#sdkModule.default();
      return this.#sdkModule;
    } catch (error) {
      throw this.#buildError(
        "sdk_load_failed",
        i18n("breez_tip.csp_warning"),
        error
      );
    }
  }

  /**
   * Clears any unlocked mnemonic from memory for this session.
   */
  clearSession() {
    this.#sessionMnemonic = null;
    this.isReady = false;
    this.prepareSummary = null;
    this.currentUserId = null;
  }

  #incrementUnlockAttempts() {
    this.unlockAttempts += 1;
    if (this.unlockAttempts > 3) {
      // Primitive backoff: slow down repeated passphrase attempts
      return new Promise((resolve) => setTimeout(resolve, 500 * this.unlockAttempts));
    }
    return Promise.resolve();
  }

  async #persistMnemonic(mnemonic, passphrase) {
    const payload = await encryptMnemonic(mnemonic, passphrase);
    localStorage.setItem(STORAGE_KEY, JSON.stringify(payload));
  }

  async #decryptStored(passphrase) {
    const stored = this.#readStoredMnemonic();
    if (!stored) {
      return null;
    }

    return decryptMnemonic(stored, passphrase);
  }

  #readStoredMnemonic() {
    const raw = localStorage.getItem(STORAGE_KEY);
    if (!raw) {
      return null;
    }

    try {
      return JSON.parse(raw);
    } catch {
      // If parsing fails, clear corrupt data to avoid breaking the flow.
      localStorage.removeItem(STORAGE_KEY);
      return null;
    }
  }

  #buildError(code, message, cause = null) {
    const error = new Error(message);
    error.code = code;
    error.cause = cause;
    this.lastError = error;
    return error;
  }
}
