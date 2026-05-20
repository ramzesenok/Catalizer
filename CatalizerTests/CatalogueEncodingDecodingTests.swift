//
//  CatalizerTests.swift
//  CatalizerTests
//
//  Created by Roman Mirzoyan on 16.02.24.
//

@testable import Catalizer
import XCTest

final class CatalogueEncodingDecodingTests: XCTestCase {
    func test() async throws {
        for _ in 0..<100 {
            for json in MockJSON.allCases {
                let catalogue = try Catalogue.initialize(from: json.payload)
                let newJSON = try await catalogue.stringify()
                let newCatalogue = try Catalogue.initialize(from: newJSON)

                XCTAssertEqual(catalogue, newCatalogue, "\(json) is failing")
            }
        }
    }

    enum MockJSON: CaseIterable {
        case jsonNoStrings
        case jsonWithEmptyString
        case jsonWithOneEnString
        case jsonWithOneEnRuString
        case jsonWithTwoEnRuStrings
        case jsonWithOneEnOneRuStrings
        case jsonWithMixedData

        var payload: String {
            switch self {
            case .jsonNoStrings:
                """
{
    "sourceLanguage" : "en",
    "strings" : {},
    "version" : "1.0"
}
"""
            case .jsonWithEmptyString:
                """
{
    "sourceLanguage" : "en",
    "strings" : {
        "test" : {}
    },
    "version" : "1.0"
}
"""
            case .jsonWithOneEnString:
                """
{
    "sourceLanguage" : "en",
    "strings" : {
        "test" : {
            "localizations" : {
                "en" : {
                    "stringUnit" : {
                        "state" : "translated",
                        "value" : "test"
                    }
                }
            }
        }
    },
    "version" : "1.0"
}
"""
            case .jsonWithOneEnRuString:
                """
{
    "sourceLanguage" : "en",
    "strings" : {
        "test" : {
            "localizations" : {
                "en" : {
                    "stringUnit" : {
                        "state" : "translated",
                        "value" : "test"
                    }
                },
                "ru" : {
                    "stringUnit" : {
                        "state" : "translated",
                        "value" : "тест"
                    }
                }
            }
        }
    },
    "version" : "1.0"
}
"""
            case .jsonWithTwoEnRuStrings:
                """
{
    "sourceLanguage" : "en",
    "strings" : {
        "test" : {
            "localizations" : {
                "en" : {
                    "stringUnit" : {
                        "state" : "translated",
                        "value" : "test"
                    }
                },
                "ru" : {
                    "stringUnit" : {
                        "state" : "translated",
                        "value" : "тест"
                    }
                }
            }
        },
        "other test" : {
            "localizations" : {
                "en" : {
                    "stringUnit" : {
                        "state" : "translated",
                        "value" : "other test"
                    }
                },
                "ru" : {
                    "stringUnit" : {
                        "state" : "translated",
                        "value" : "другой тест"
                    }
                }
            }
        }
    },
    "version" : "1.0"
}
"""
            case .jsonWithOneEnOneRuStrings:
                """
{
    "sourceLanguage" : "en",
    "strings" : {
        "test" : {
            "localizations" : {
                "ru" : {
                    "stringUnit" : {
                        "state" : "translated",
                        "value" : "тест"
                    }
                }
            }
        },
        "other test" : {
            "localizations" : {
                "en" : {
                    "stringUnit" : {
                        "state" : "translated",
                        "value" : "other test"
                    }
                }
            }
        }
    },
    "version" : "1.0"
}
"""
            case .jsonWithMixedData:
                """
{
    "sourceLanguage" : "en",
    "strings" : {
        "%lld, plural!" : {
            "localizations" : {
                "en" : {
                    "variations" : {
                        "device" : {
                            "appletv" : {
                                "stringUnit" : {
                                    "state" : "needs_review",
                                    "value" : "%lld, plural!"
                                }
                            },
                            "applevision" : {
                                "variations" : {
                                    "plural" : {
                                        "one" : {
                                            "stringUnit" : {
                                                "state" : "needs_review",
                                                "value" : "%lld, plural!"
                                            }
                                        },
                                        "other" : {
                                            "stringUnit" : {
                                                "state" : "needs_review",
                                                "value" : "%lld, plural!"
                                            }
                                        }
                                    }
                                }
                            },
                            "ipad" : {
                                "variations" : {
                                    "plural" : {
                                        "one" : {
                                            "stringUnit" : {
                                                "state" : "needs_review",
                                                "value" : "%lld, plural!"
                                            }
                                        },
                                        "other" : {
                                            "stringUnit" : {
                                                "state" : "needs_review",
                                                "value" : "%lld, plural!"
                                            }
                                        },
                                        "zero" : {
                                            "stringUnit" : {
                                                "state" : "needs_review",
                                                "value" : "%lld, plural!"
                                            }
                                        }
                                    }
                                }
                            },
                            "other" : {
                                "stringUnit" : {
                                    "state" : "needs_review",
                                    "value" : "%lld, plural!"
                                }
                            }
                        }
                    }
                },
                "ru" : {
                    "variations" : {
                        "device" : {
                            "appletv" : {
                                "stringUnit" : {
                                    "state" : "new",
                                    "value" : "%lld, plural!"
                                }
                            },
                            "applevision" : {
                                "variations" : {
                                    "plural" : {
                                        "few" : {
                                            "stringUnit" : {
                                                "state" : "translated",
                                                "value" : "%lld тест"
                                            }
                                        },
                                        "many" : {
                                            "stringUnit" : {
                                                "state" : "new",
                                                "value" : "%lld, plural!"
                                            }
                                        },
                                        "one" : {
                                            "stringUnit" : {
                                                "state" : "new",
                                                "value" : "%lld, plural!"
                                            }
                                        },
                                        "other" : {
                                            "stringUnit" : {
                                                "state" : "translated",
                                                "value" : "%lld, тесты!"
                                            }
                                        }
                                    }
                                }
                            },
                            "ipad" : {
                                "variations" : {
                                    "plural" : {
                                        "few" : {
                                            "stringUnit" : {
                                                "state" : "translated",
                                                "value" : "%lld, кверти!"
                                            }
                                        },
                                        "many" : {
                                            "stringUnit" : {
                                                "state" : "new",
                                                "value" : "%lld, plural!"
                                            }
                                        },
                                        "one" : {
                                            "stringUnit" : {
                                                "state" : "new",
                                                "value" : "%lld, plural!"
                                            }
                                        },
                                        "other" : {
                                            "stringUnit" : {
                                                "state" : "new",
                                                "value" : "%lld, plural!"
                                            }
                                        },
                                        "zero" : {
                                            "stringUnit" : {
                                                "state" : "new",
                                                "value" : "%lld, plural!"
                                            }
                                        }
                                    }
                                }
                            },
                            "other" : {
                                "stringUnit" : {
                                    "state" : "new",
                                    "value" : "%lld, plural!"
                                }
                            }
                        }
                    }
                }
            }
        },
        "%lld, world!" : {
            "localizations" : {
                "en" : {
                    "variations" : {
                        "plural" : {
                            "one" : {
                                "stringUnit" : {
                                    "state" : "needs_review",
                                    "value" : "%lld, world!"
                                }
                            },
                            "other" : {
                                "stringUnit" : {
                                    "state" : "translated",
                                    "value" : "%lld, worlds!"
                                }
                            }
                        }
                    }
                },
                "ru" : {
                    "variations" : {
                        "plural" : {
                            "few" : {
                                "stringUnit" : {
                                    "state" : "translated",
                                    "value" : "%lld, миры!"
                                }
                            },
                            "many" : {
                                "stringUnit" : {
                                    "state" : "new",
                                    "value" : "%lld, worlds!"
                                }
                            },
                            "one" : {
                                "stringUnit" : {
                                    "state" : "translated",
                                    "value" : "%lld мир"
                                }
                            },
                            "other" : {
                                "stringUnit" : {
                                    "state" : "new",
                                    "value" : "%lld, worlds!"
                                }
                            }
                        }
                    }
                }
            }
        },
        "Empty" : {

        },
        "Hello, world!" : {
            "localizations" : {
                "en" : {
                    "variations" : {
                        "device" : {
                            "iphone" : {
                                "stringUnit" : {
                                    "state" : "translated",
                                    "value" : "Hello, iphone!"
                                }
                            },
                            "other" : {
                                "stringUnit" : {
                                    "state" : "new",
                                    "value" : "Hello, world!"
                                }
                            }
                        }
                    }
                },
                "ru" : {
                    "variations" : {
                        "device" : {
                            "iphone" : {
                                "stringUnit" : {
                                    "state" : "translated",
                                    "value" : "Привет, айфон"
                                }
                            },
                            "other" : {
                                "stringUnit" : {
                                    "state" : "new",
                                    "value" : "Hello, world!"
                                }
                            }
                        }
                    }
                }
            }
        },
        "Normal" : {
            "localizations" : {
                "ru" : {
                    "stringUnit" : {
                        "state" : "translated",
                        "value" : "Нормально"
                    }
                }
            }
        }
    },
    "version" : "1.0"
}
"""
            }
        }
    }
}
