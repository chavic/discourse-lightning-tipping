import { withPluginApi } from "discourse/lib/plugin-api";
import BreezTipButton from "../components/breez-tip-button";
import BreezTipPreferences from "../components/breez-tip-preferences";

export default {
  name: "breez-tip",

  initialize(owner) {
    const siteSettings = owner.lookup("service:site-settings");

    if (!siteSettings.breez_tip_enabled) {
      return;
    }

    withPluginApi((api) => {
      api.addTrackedPostProperties("breez_tip_receiver");

      api.registerValueTransformer(
        "post-menu-buttons",
        ({ value: dag, context: { post, buttonKeys } }) => {
          const currentUser = api.getCurrentUser();

          if (!currentUser || !post.breez_tip_receiver) {
            return;
          }

          if (currentUser.id === post.user_id) {
            return;
          }

          dag.add("breez-tip", BreezTipButton, { after: buttonKeys.LIKE });
        }
      );

      api.renderInOutlet("user-custom-preferences", BreezTipPreferences);
    });
  },
};
