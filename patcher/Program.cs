// Patch InControl.dll for Blacksad on macOS.
// Xbox360MacProfile also matches the macOS synthetic gamepad "Microsoft GamePad-1".
// Also counts button presses shorter than one frame.
using Mono.Cecil;
using Mono.Cecil.Cil;

var inputPath = args[0];
var outputPath = args[1];

var resolver = new DefaultAssemblyResolver();
resolver.AddSearchDirectory(Path.GetDirectoryName(inputPath));
var readerParams = new ReaderParameters { AssemblyResolver = resolver };
using var assembly = AssemblyDefinition.ReadAssembly(inputPath, readerParams);
var module = assembly.MainModule;

MethodDefinition Method(string typeName, string name) =>
    module.GetType(typeName).Methods.Single(m => m.Name == name && m.HasBody);

void ReplaceStrings(MethodDefinition method, Dictionary<string, string> map)
{
    int changed = 0;
    foreach (var ins in method.Body.Instructions)
    {
        if (ins.OpCode != OpCodes.Ldstr) continue;
        if (!map.TryGetValue((string)ins.Operand, out var newText)) continue;
        ins.Operand = newText;
        changed++;
    }
    if (changed != map.Count) throw new Exception($"strings {changed}/{map.Count}");
}

ReplaceStrings(Method("InControl.Xbox360MacProfile", ".ctor"), new()
{
    ["Mad Catz, Inc. Mad Catz FPS Pro GamePad"] = "Microsoft GamePad-1",
    ["Mad Catz, Inc. MadCatz Call of Duty GamePad"] = "Microsoft GamePad-2",
});

// Skip raw Bluetooth gamepads: macOS also exposes each one as a clean
// synthetic "Microsoft GamePad-N", and the raw D-pad axis gets stuck.
ReplaceStrings(Method("InControl.UnityInputDeviceManager", "DetectJoystickDevice"), new()
{
    ["webcam"] = "Wireless Controller",
});

// Mashing: a press and release inside one frame is lost by GetKey.
// Read GetKey || GetKeyDown so such a press counts for one frame.
PatchButtonRead();

void PatchButtonRead()
{
    var read = Method("InControl.UnityInputDevice", "ReadRawButtonState");
    var getKey = read.Body.Instructions
        .Where(i => i.OpCode == OpCodes.Call)
        .Select(i => (MethodReference)i.Operand)
        .Single(m => m.Name == "GetKey");
    var getKeyDown = new MethodReference("GetKeyDown", getKey.ReturnType, getKey.DeclaringType);
    getKeyDown.Parameters.Add(new ParameterDefinition(getKey.Parameters[0].ParameterType));

    var callGetKey = read.Body.Instructions.Single(i => i.Operand == getKey);
    var ret = callGetKey.Next;
    var il = read.Body.GetILProcessor();
    var pushTrue = il.Create(OpCodes.Ldc_I4_1);
    il.InsertBefore(ret, il.Create(OpCodes.Brtrue, pushTrue));
    il.InsertBefore(ret, il.Create(OpCodes.Ldloc_0));
    il.InsertBefore(ret, il.Create(OpCodes.Call, getKeyDown));
    il.InsertBefore(ret, il.Create(OpCodes.Ret));
    il.InsertBefore(ret, pushTrue);
    Console.WriteLine("button read patched");
}

assembly.Write(outputPath);
Console.WriteLine($"patched -> {outputPath}");
return 0;
