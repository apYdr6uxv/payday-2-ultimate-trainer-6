module.exports = class MissionStore {
    state = {};
    defaultState = {
        enableXRay: false,
        enablePreventAlarmTriggering: false,
        enableSubdueOnAlert: false,
        enableSubdueOnDetection: false,
        enableSubdueOnSuspicion: false,
        enableSubdueAggressiveEnemiesOnSight: false,
        enableKillUnsubduableAggressiveEnemiesOnSight: false,
        enableNoClip: false,
        enableInvisiblePlayer: false,
        enableDisableAI: false,
        enableDisablePoliceTruckTurrets: false,
        enableDisableCameras: false,
        enableRemoveTeamAI: false,
        enableSuspendPointOfNoReturnTimer: false,
        enableUnlimitedPagers: false,
        enableAutoAnswerPagers: false,
        enableInstantDrilling: false,
        enableCarryStacker: false,
        enableNoCivilianKillPenalty: false,
        noClipSpeed: 10,
        replenishType: "equipment",
        enableSlowMotion: false,
        slowMotionWorldSpeed: 0.2,
        slowMotionPlayerSpeed: 0.5
    };

    constructor() {
        this.reset();
    }

    reset() {
        this.state = { ...this.defaultState };
    }

    setState(state) {
        this.state = { ...state };
    }
};
