// Global-namespace ScriptableSystemRequest subclasses (NO module header!)
// Required by Patch 2.51 native ScriptableSystem::QueueRequest RTTI lookup ("On" + GetClassName()).

public class Cb2079NpcMeleeConvertRequest extends ScriptableSystemRequest {
    public let npc: wref<NPCPuppet>;
    public let entityId: EntityID;
}

public class Cb2079VehicleAttachRequest extends ScriptableSystemRequest {
    public let vehicle: wref<VehicleObject>;
    public let recordId: TweakDBID;
}
