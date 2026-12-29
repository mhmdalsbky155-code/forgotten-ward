class_name Story
extends RefCounted

# All narrative text. Letters are read in the letter panel; clues are written
# into the notebook automatically when found.

const TITLE := "THE FORGOTTEN WARD"

const LETTERS := {
	"note_ward_sealed": {
		"head": "SISTER'S NOTE",
		"date": "12 March 1994",
		"body": "Ward B is sealed as of tonight. Do not admit anyone past the double doors.\n\nThe girl in 44 still calls out at night. I have stopped answering. God forgive me, I have stopped answering.\n\nIf the administration asks, the ward is empty."
	},
	"letter_1": {
		"head": "PATIENT 44",
		"date": "undated",
		"body": "They wrote a number on my wrist this morning. 44.\n\nI had a name before. I am sure I had a name. When I try to say it out loud the sister tells me to be quiet, and the quiet takes it away again.\n\nIf you are reading this, do not let them write on your wrist."
	},
	"letter_2": {
		"head": "NIGHT",
		"date": "1994",
		"body": "They tie my hands to the rail at night. The sister says it is for my own good.\n\nIt is not for my own good. The thing that follows me does not need hands. It stands at the foot of the bed and it waits for me to fall asleep, and when I wake it is closer.\n\nMy aunt paid a man in the village to bind it. He took my hair and a doll and he tied them together. He said it would keep the thing away from the house.\n\nIt kept it away from the house. It did not keep it away from me."
	},
	"letter_3": {
		"head": "THE DOCTOR",
		"date": "1994",
		"body": "The doctor comes at three. He does not look at my face, only at the chart.\n\nHe writes: hysterical. Bewitched. Malnourished.\n\nHe does not believe any of it. He writes it so that someone else signs the paper and he can go home.\n\nAt night a nurse comes with a needle. She is kind. She says it will help me sleep. It does not help. It makes the room slow and the thing faster."
	},
	"letter_4": {
		"head": "UNDER THE BAND",
		"date": "1994",
		"body": "Before they took my pen I wrote my name under the band, on the inside of my wrist, where the plastic does not cover.\n\nMARIAM.\n\nThat is all. That is everything. If the band ever comes off, my name comes with it."
	},
	"letter_5": {
		"head": "THE COLD ROOM",
		"date": "1994",
		"body": "They put me in the cold room and forgot which drawer.\n\nI can hear them counting at night. One, two, three. They count one short. They never notice which one is missing, because the missing one is me and I am not making a sound any more.\n\nThe doll is not with me. The doctor took it. He said a thing like that should be locked away, not burned. He said it like he was being careful with me.\n\nIt is in a locker. He wrote the numbers somewhere. He was always writing numbers."
	},
	"file_44": {
		"head": "PATIENT FILE - 44",
		"date": "14 March 1994",
		"body": "NAME: withheld\nAGE: approx. 24\nADMITTED: 11 March 1994, by family. Presenting: agitation, refusal of food, claims of a following presence.\nNEXT OF KIN: none recorded. Family did not return.\n\nCOURSE: deterioration over 72 hours. No response to sedation.\n\nCAUSE OF DEATH: respiratory failure, secondary to wrong administration.\n\nINJECTION GIVEN 03:10. VIAL MISLABELLED BY PHARMACY. NO DISCIPLINARY ACTION RECORDED.\n\nNOTE (Dr. H.): The patient's belongings were sealed in locker 27, third floor. The ward is to be closed. I will not be returning."
	},
	"letter_6": {
		"head": "THE MAN WHO CAME BACK",
		"date": "1994, later",
		"body": "The man who did it came back. He stood in the doorway with his hat in his hands and he said: it will keep you.\n\nHe took the doll from my belongings and he tied my hair around its throat, and he put it in the locker and turned the lock three times.\n\nHe said: thirteen, twenty-seven, four. He said it out loud like a prayer, and then he said sorry, and then he left, and the door was sealed behind him.\n\nDo not hold the doll with your bare hands. It remembers who it was made for."
	},
	"letter_7": {
		"head": "THE WAY BACK",
		"date": "no date",
		"body": "If someone ever finds this, there is a way to undo it. It is not a prayer and it is not a fire. It is three things in one room.\n\nOne: my name. My real name, said out loud, not the number.\n\nTwo: the thing I was tied to. It has to be brought back to where it was made.\n\nThree: the room on the top floor where he did it. The sealed room. It has been closed since the spring.\n\nPut them together and say my name and I will be gone. I will not be angry. I am only tired, and cold, and I would like to be called something."
	},
	"letter_8": {
		"head": "WHAT I AM NOW",
		"date": "no date",
		"body": "I do not know what I am now. I know the corridors. I know which lights are dead and which one still hums above the nurses' station.\n\nI know the sound of the front door at night. I know every person who has come through it in thirty years, and every one of them walked past my ward without stopping.\n\nYou stopped. I do not know why you stopped.\n\nDo not be afraid of me. I am not the thing that was sent. I am the girl it was sent for."
	}
}

const CLUES := {
	"code_ward": "Ward door code: 4173 (from the duty slip in reception).",
	"cctv": "CCTV: the doctor entered the cold room at 03:10. He was carrying something small.",
	"morgue_code": "Cold room keypad: 0310 - the time on the tape.",
	"vials": "Medicine cabinet: the order on the trolley card was blue, amber, clear, red.",
	"locker": "Locker 27 combination: 13 - 27 - 4. He said it out loud like a prayer.",
	"generator": "Backup generator: red to A, blue to C, yellow to D, black to B.",
	"frequency": "Intercom maintenance tag: 87.6 MHz. 'She talks on the old band.'",
	"valves": "Hydrotherapy: cold 2.4, warm 1.1, drain 3.6.",
	"name": "Her name is MARIAM. It was written under the wristband.",
	"ritual": "The way back: her name, the thing she was bound to, and the sealed room.",
	"fuses": "Fuse panel: 5A, 15A, 30A from left to right.",
	"scale": "Pharmacy scale: 5, 3 and 1 gram weights balance the pan.",
	"xray": "X-ray lightbox: order the films oldest to newest to read the marker."
}

const PROMPTS := {
	"start": "The front doors are chained. Someone has left a way in through the ambulance bay.",
	"floor1": "Ground floor. Reception, waiting hall, and the way up.",
	"floor2": "Ward B. The doors were sealed in 1994. They are not sealed now.",
	"floor3": "Diagnostics. Radiology, the laboratory, and the cold room.",
	"floor4": "The top floor. Isolation, the chapel, and the sealed room.",
	"ending_good": "You said her name. The cold goes out of the room like a held breath.\n\nThe last thing that comes through the intercom is not her voice. It is the thing that wore her, and it sounds almost gentle:\n\n\"Someone finally noticed her.\"",
	"ending_bad": "The room stays cold."
}

const ROOM_NAMES := {
	"reception": "Reception",
	"waiting": "Waiting Hall",
	"triage": "Triage",
	"er": "Emergency Bay",
	"staff": "Staff Room",
	"cctv": "Security Office",
	"ward": "Ward B",
	"nurse": "Nurses' Station",
	"med": "Medicine Room",
	"decon": "Decontamination",
	"laundry": "Laundry",
	"store": "Supply Store",
	"xray": "Radiology",
	"lab": "Laboratory",
	"morgue": "Cold Room",
	"records": "Records",
	"generator": "Generator Room",
	"iso": "Isolation",
	"hydro": "Hydrotherapy",
	"chapel": "Chapel",
	"sealed": "The Sealed Room",
	"stairs": "Stairwell"
}
